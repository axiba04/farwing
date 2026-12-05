import Foundation
import Combine
import UIKit
import FarwingProtocol
import FarwingNetwork
import FarwingSessionCore

@MainActor final class RemoteSession: Identifiable {
    let id = UUID(), title: String, purpose: API.Purpose, watchOnly: Bool, devicePreferenceKey: String
    let session: ControllerSession
    let transfers: SessionTransferManager
    var relaunch: ((Bool) async throws -> Void)?
    var displayRestore = SessionDisplayRestore(), requestedControl = false
    var observations = Set<AnyCancellable>()
    init(title: String, purpose: API.Purpose, watchOnly: Bool, key: String, session: ControllerSession) {
        self.title = title; self.purpose = purpose; self.watchOnly = watchOnly; devicePreferenceKey = key; self.session = session
        transfers = SessionTransferManager(session.files)
    }
}
@MainActor final class SessionCoordinator: ObservableObject {
    @Published private(set) var current: RemoteSession?
    @Published private(set) var isPresented = true
    private let repository: FarwingRepository, runtime: WebRtcRuntime, launches = AsyncMutex()
    private var accountObserver: AnyCancellable?
    private var closingSessions = Set<UUID>()
    init(repository: FarwingRepository, runtime: WebRtcRuntime) {
        self.repository = repository; self.runtime = runtime
        accountObserver = repository.$preferences.map { AccountIdentity(server: $0.server, credentials: $0.credentials, local: $0.lanOnly) }.removeDuplicates().dropFirst().sink { [weak self] _ in
            guard let id = self?.current?.id else { return }; Task { await self?.stop(id: id) }
        }
    }
    private struct AccountIdentity: Equatable { let server: ServerConfiguration?; let credentials: Credentials; let local: Bool }
    func device(_ id: String, title: String, purpose: API.Purpose = .desktop, watchOnly: Bool = false) async throws {
        let c = try repository.requireConnection(account: true), visit = UUID().uuidString.lowercased()
        let presence = repository.presenceStatus == .online ? repository.presence : nil
        let connector = SessionConnectors.device(c, presence: presence, deviceId: id, purpose: purpose, visit: visit)
        try await launch(title: title, purpose: purpose, watchOnly: watchOnly, key: "device:\(id)", visit: visit, connector: connector)
    }
    func assist(_ target: String, code: String?) async throws {
        let target = assistDigits(target); guard target.count == 9 else { throw AppFailure("请输入 9 位协助设备号") }
        let c = try repository.requireConnection(), visit = UUID().uuidString.lowercased()
        try await launch(title: formatAssistId(target), purpose: .desktop, watchOnly: false, key: "assist:\(target)", visit: visit, connector: SessionConnectors.assist(c, target: target, accessCode: code, visit: visit))
    }
    func direct(address: String, port: String, method: DirectConnectClient.Authorization, known: KnownLanHost?) async throws {
        let address = try directAddress(address), port = try directPort(port), key = repository.key
        let name = repository.preferences.alias.isEmpty ? UIDevice.current.model : repository.preferences.alias
        let client = DirectConnectClient(key: key, name: name, version: "0.1.0")
        let expected = known ?? repository.preferences.knownHosts.first { $0.address == address && $0.port == port }
        let connector: SessionConnector = { [weak repository] in
            let connection = try await client.connect(host: address, port: port, authorization: method, expectedDeviceId: expected?.deviceId)
            do {
                guard expected == nil || expected?.publicKey == connection.host.publicKey else { throw AppFailure("此主机的设备公钥发生变化，请核对身份") }
                try Task.checkCancellation()
                try await repository?.rememberHost(connection.host.deviceId, key: connection.host.publicKey, name: connection.host.name, address: address, port: port)
                return SessionAdmission(signaling: DirectSessionSignaling(connection), expectedHostId: connection.host.deviceId, expectedPublicKey: connection.host.publicKey, pakeKey: connection.pakeKey)
            } catch { connection.close(); throw error }
        }
        try await launch(title: expected?.name ?? address, purpose: .desktop, watchOnly: false, key: "lan:\(expected?.deviceId ?? "\(address):\(port)")", visit: UUID().uuidString.lowercased(), connector: connector)
    }
    private func launch(title: String, purpose: API.Purpose, watchOnly: Bool, key: String, visit: String, connector: @escaping SessionConnector) async throws {
        try await launches.withLock { try await self.launchSerial(title: title, purpose: purpose, watchOnly: watchOnly, key: key, visit: visit, connector: connector) }
    }
    private func launchSerial(title: String, purpose: API.Purpose, watchOnly: Bool, key: String, visit: String, connector: @escaping SessionConnector, initialRelay: Bool = false, replacing: UUID? = nil) async throws {
        if let replacing, let previous = current, previous.id == replacing {
            // Keep the cover presented while replacing an ended session. A transient nil
            // can finish dismissing the old cover after the new connection has started.
            previous.observations.removeAll(); await previous.transfers.dispose(); await previous.session.stop()
            guard current?.id == replacing, !closingSessions.contains(replacing) else { throw CancellationError() }
        } else { await stop() }
        try Task.checkCancellation()
        let screen = UIScreen.main.nativeBounds, prefs = repository.preferences
        let video = purpose == .desktop || purpose == .diagnostics || purpose == .camera
        let decoders = video ? runtime.decoders : []
        guard !video || !decoders.isEmpty else { throw AppFailure("此设备没有可用的 H.264 / AV1 解码器") }
        let options = SessionJSON.ConnectOptions(decoders: decoders, display: SessionJSON.LocalDisplay(width: UInt32(screen.width), height: UInt32(screen.height), scale: 100), stream: DecoderCapabilities.stream(prefs.effectiveStream(key, watchOnly: watchOnly), decoders: decoders))
        let session = ControllerSession(runtime: runtime, key: repository.key, connector: connector, options: options, purpose: purpose, visit: visit, preferences: prefs.remote, initialRelay: initialRelay)
        let remote = RemoteSession(title: title, purpose: purpose, watchOnly: watchOnly, key: key, session: session); current = remote; isPresented = true
        let previousId = remote.id
        remote.relaunch = { [weak self] relay in
            guard let self else { return }
            try await self.launches.withLock {
                guard await self.current?.id == previousId else { return }
                try await self.launchSerial(title: title, purpose: purpose, watchOnly: watchOnly, key: key, visit: visit, connector: connector, initialRelay: relay, replacing: previousId)
            }
        }
        remote.transfers.$items.combineLatest(remote.transfers.$importing).sink { [weak self, weak remote] items, importing in
            guard let self, let remote, self.current === remote, !self.isPresented, purpose == .files, !importing,
                  !items.isEmpty, items.allSatisfy({ !$0.preparing && ($0.state == .complete || $0.state == .cancelled) }) else { return }
            Task { await self.stop(id: remote.id) }
        }.store(in: &remote.observations)
        session.$state.sink { [weak self, weak remote] state in
            guard state.ended, let self, let remote else { return }
            Task { await remote.transfers.dispose(); if !self.isPresented { await self.stop(id: remote.id) } }
        }.store(in: &remote.observations)
        session.$controlReady.combineLatest(session.$peer).sink { [weak self, weak remote] ready, peer in
            guard let self, let remote, self.current === remote else { return }
            if ready && !remote.requestedControl && !watchOnly && purpose == .desktop {
                remote.requestedControl = true; Task { try? await session.requestControl(true, automatic: true) }
            }
            if let plan = remote.displayRestore.take(ready: ready, purpose: purpose, watchOnly: watchOnly, saved: self.repository.preferences.effectiveDisplay(key), displays: peer.displays, permissions: peer.permissions, features: peer.features) {
                Task {
                    if plan.capture { try? await session.display.capture(plan.target) }
                    if let mode = plan.mode { try? await session.display.setMode(plan.target, width: mode.width, height: mode.height) }
                    if let scale = plan.scale { try? await session.display.setScale(plan.target, scale: scale) }
                }
            }
        }.store(in: &remote.observations)
        session.start()
    }
    func stop(id: UUID? = nil) async {
        guard let remote = current, id == nil || id == remote.id else { return }
        guard closingSessions.insert(remote.id).inserted else { return }; defer { closingSessions.remove(remote.id) }
        remote.observations.removeAll(); await remote.transfers.dispose(); await remote.session.stop(); if current === remote { current = nil; isPresented = false }
    }
    func continueTransfers(id: UUID) { guard let remote = current, remote.id == id, remote.transfers.activeCount > 0 else { return }; remote.transfers.allowBackground(); isPresented = false }
    func resume() { if current != nil { isPresented = true } }
    func reconnect(id: UUID, relay: Bool = false) async throws {
        guard let remote = current, remote.id == id else { return }
        if remote.session.state.ended { try await remote.relaunch?(relay) }
        else if relay { try await remote.session.setRelayOnly(true) }
        else { try await remote.session.reconnect() }
    }
}
