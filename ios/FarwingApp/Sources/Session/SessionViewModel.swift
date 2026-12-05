import SwiftUI
import Combine
import UIKit
import WebRTC
import FarwingProtocol
import FarwingNetwork
import FarwingSessionCore

@MainActor final class SessionViewModel: ObservableObject {
    let remote: RemoteSession
    let repository: FarwingRepository
    let coordinator: SessionCoordinator
    let inputQueue: SessionInputQueue
    @Published var panel = SessionPanel.none
    @Published var drawerPage = DrawerPage.home
    @Published var confirmation: SessionConfirmation?
    @Published var message: String?
    @Published var transform = SessionViewportMath.Transform()
    @Published var stageSize = CGSize.zero
    @Published var annotation = AnnotationState()
    @Published var clipboardSync = true
    @Published var watchOnly: Bool
    @Published var wantsCursor = true
    @Published var localPointer = NormalizedPointer()
    @Published var keyboardHeight: CGFloat = 0
    @Published var toolbar = SessionToolbarStateMachine()
    @Published var elapsed: Int64 = 0
    @Published var firstRendered = false
    private var tasks: [Task<Void, Never>] = []
    private var observations = Set<AnyCancellable>()
    private var resumed = true
    private var clipboardFailureAt: TimeInterval = -.infinity
    private var messageJob: Task<Void, Never>?
    private let startedAt = ProcessInfo.processInfo.systemUptime
    private var displayIdentity: Int32?
    private var mounted = false
    var session: ControllerSession { remote.session }
    var preferences: RemotePreferences { repository.preferences.remote }
    var displayPreference: EffectiveDisplayPreference { repository.preferences.effectiveDisplay(remote.devicePreferenceKey) }
    var screen: Fpp.Display? { session.peer.displays?.displays.first { $0.id == session.peer.displays?.active } }
    var track: RTCVideoTrack? { session.video[Int(screen?.track ?? 0)] }
    var geometry: SessionViewportMath.Geometry? {
        try? SessionViewportMath.Geometry(width: Int(stageSize.width), height: Int(stageSize.height), videoWidth: screen.map { Int($0.width) } ?? max(session.qos.width ?? 1920, 1), videoHeight: screen.map { Int($0.height) } ?? max(session.qos.height ?? 1080, 1), fill: displayPreference.fillScreen)
    }
    var viewport: VideoViewport? { try? geometry?.viewport(screen: screen?.id ?? 0, transform: transform) }
    var hasControl: Bool { session.controlReady && session.peer.controlHeld && !watchOnly && resumed && confirmation == nil }
    var gesturesEnabled: Bool { hasControl && (panel == .none || panel == .keyboard) }
    var canDisplay: Bool { session.peer.permissions.contains(Caps.DISPLAY) && session.peer.features.contains(FppFeature.DISPLAY_CONFIG) }
    var canVirtual: Bool { session.peer.permissions.contains(Caps.DISPLAY) && session.peer.features.contains(FppFeature.DISPLAY_VIRTUAL) }
    var canPower: Bool { repository.account && session.peer.permissions.contains(Caps.POWER) && !session.hostDeviceId.isEmpty && !remote.devicePreferenceKey.hasPrefix("lan:") }
    var network: SessionNetworkStatus {
        SessionNetworkStatus(qos: session.qos, forwarded: session.peer.forwardedMedia, elapsedSeconds: elapsed, network: session.usingCellular ? "移动网络" : (session.qos.lan ? "局域网" : "Wi-Fi / 有线"), track: session.peer.stream?.tracks.first { $0.screen == screen?.id }, displayRefreshHz: Float(UIScreen.main.maximumFramesPerSecond), lowLatencyDecoder: .unsupported, stream: session.peer.stream?.settings ?? Fpp.StreamSettings())
    }
    init(remote: RemoteSession, repository: FarwingRepository, coordinator: SessionCoordinator) {
        self.remote = remote; self.repository = repository; self.coordinator = coordinator
        watchOnly = remote.watchOnly; inputQueue = SessionInputQueue(remote.session.input)
        inputQueue.onError = { [weak self] text in self?.toast(text); self?.updateGate() }
        remote.session.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &observations)
        repository.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &observations)
    }
    func start() {
        guard !mounted else { return }; mounted = true
        tasks.append(Task { [weak self, engine = session.annotation] in for await value in engine.state.stream() { guard let self else { return }; self.annotation = value } })
        tasks.append(Task { [weak self, engine = session.input] in for await value in engine.localPointer.stream() { guard let self else { return }; self.localPointer = value } })
        tasks.append(Task { [weak self, engine = session.clipboard] in for await text in engine.remoteText.stream() { guard let self else { return }; if self.clipboardSync && self.resumed { UIPasteboard.general.string = text } } })
        tasks.append(Task { [weak self, engine = session.clipboard] in for await event in engine.syncEvents.stream() {
            guard let self else { return }
            if case .failed(let reason) = event, ProcessInfo.processInfo.systemUptime - self.clipboardFailureAt >= 8 {
                self.clipboardFailureAt = ProcessInfo.processInfo.systemUptime
                let detail = reason == .timeout ? "超时" : reason == .permissionDenied ? "权限受限" : "传输异常"
                self.toast("剪贴板同步失败（\(detail)），可在面板中手动拉取")
            }
        } })
        tasks.append(Task { [weak self] in while !Task.isCancelled { try? await sleepMilliseconds(250); guard !Task.isCancelled, let self else { return }; self.elapsed = Int64(ProcessInfo.processInfo.systemUptime - self.startedAt); self.updateToolbar(); self.toolbar.tick(now: self.now) } })
        if remote.purpose == .files { setPanel(.files) }
        updateGate()
    }
    func stopUI() {
        mounted = false; tasks.forEach { $0.cancel() }; tasks.removeAll(); messageJob?.cancel()
        inputQueue.release(); session.renderedFrames(nil)
    }
    var now: Int64 { Int64(ProcessInfo.processInfo.systemUptime * 1_000) }
    func toast(_ text: String) { message = text; messageJob?.cancel(); messageJob = Task { try? await sleepMilliseconds(3_000); if !Task.isCancelled { message = nil } } }
    func run(_ work: @escaping @MainActor () async throws -> Void) { Task { do { try await work() } catch is CancellationError {} catch { toast(userMessage(error)) } } }
    func setPanel(_ value: SessionPanel) {
        let previous = panel; panel = value
        if previous == .annotations && value != .annotations { run { try await self.session.annotation.show(false) } }
        if value == .annotations { run { try await self.session.annotation.show(true) } }
        updateGate(); updateToolbar()
    }
    func foreground(_ active: Bool) { resumed = active; if !active { inputQueue.release() }; updateGate() }
    func updateGate() {
        let allow = resumed && !watchOnly && confirmation == nil && (panel == .none || panel == .keyboard)
        let session = session; inputQueue.send { _ in await session.setInputFocus(allow) }
    }
    func updateToolbar() { toolbar.update(now: now, playing: session.state == .playing, mode: preferences.toolbarVisibility, panelOpen: panel == .controls, keyboard: panel == .keyboard, files: panel == .files, annotations: panel == .annotations) }
    func interact() { toolbar.interact(now: now) }
    func resetZoom() { transform = .init() }
    func resize(_ size: CGSize) { if stageSize != size { stageSize = size; transform = geometry?.constrain(transform) ?? .init() } }
    func pan(_ dx: CGFloat, _ dy: CGFloat) { transform = geometry?.constrain(.init(zoom: transform.zoom, panX: transform.panX + Float(dx), panY: transform.panY + Float(dy))) ?? transform }
    func pinch(_ factor: CGFloat, from: CGPoint, to: CGPoint) { transform = geometry?.pinch(transform: transform, factor: Float(factor), oldX: Float(from.x), oldY: Float(from.y), x: Float(to.x), y: Float(to.y)) ?? transform }
    func screenChanged() { if displayIdentity != screen?.id { displayIdentity = screen?.id; firstRendered = false; resetZoom(); session.renderedFrames(nil) } }
    func rendered(_ count: Int64?) { session.renderedFrames(count); firstRendered = count.map { $0 > 0 } ?? false }
    func updatePreferences(_ change: (inout RemotePreferences) -> Void) {
        do { try repository.updatePreferences { change(&$0.remote) }; let value = preferences; run { try await self.session.updatePreferences(value) } }
        catch { toast(userMessage(error)) }; updateToolbar()
    }
    func saveDisplay(_ global: (inout RemotePreferences) -> Void = { _ in }, device: (inout DeviceDisplayPreference) -> Void) {
        do { try repository.updatePreferences { global(&$0.remote); $0.updateDeviceDisplayPref(remote.devicePreferenceKey, device) } } catch { toast(userMessage(error)) }
    }
    func fps(_ fps: UInt32) { run { try await self.session.display.stream(Fpp.StreamRequest(fps: fps)); self.saveDisplay({ $0.fps = fps }, device: { $0.fps = fps }) } }
    func quality(_ value: SessionJSON.Quality, kbps: UInt32? = nil) {
        let rate = UInt32(snapBitrateKbps(Int(kbps ?? displayPreference.customBitrateKbps)))
        let wire = [SessionJSON.Quality.auto: Fpp.Quality.auto, .low: .low, .standard: .standard, .high: .high, .ultra: .ultra, .custom: .custom][value]!
        run { try await self.session.display.stream(Fpp.StreamRequest(quality: wire.rawValue, bitrateKbps: value == .custom ? rate : 0)); self.saveDisplay({ $0.quality = value; $0.customBitrateKbps = rate }, device: { $0.quality = value; $0.customBitrateKbps = rate }) }
    }
    func codec(_ value: SessionJSON.Codec?) { run { try await self.session.display.stream(Fpp.StreamRequest(codec: value.map { $0 == .h264 ? Fpp.Codec.h264.rawValue : Fpp.Codec.av1.rawValue } ?? Fpp.Codec.unspecified.rawValue)); self.updatePreferences { $0.codec = value } } }
    func fill(_ value: Bool) { saveDisplay({ $0.fillScreen = value }, device: { $0.fillScreen = value }); resetZoom() }
    func capture(_ id: Int32) { firstRendered = false; toast("正在切换至 " + (session.peer.displays?.displays.first { $0.id == id }.map(screenTitle) ?? "屏幕")); run { try await self.session.display.capture(id); self.saveDisplay(device: { $0.screenId = Int(id) }) } }
    func switchScreen(_ step: Int = 1) { let screens = session.peer.displays?.displays ?? []; guard screens.count > 1 else { return }; let index = screens.firstIndex { $0.id == screen?.id } ?? 0; capture(screens[(index + step % screens.count + screens.count) % screens.count].id) }
    func resolution(_ size: Fpp.Size) { guard let screen else { return }; run { try await self.session.display.setMode(screen.id, width: size.width, height: size.height); self.saveDisplay(device: { $0.screenId = Int(screen.id); $0.width = size.width; $0.height = size.height }) } }
    func scale(_ percent: UInt32) { guard let screen else { return }; run { try await self.session.display.setScale(screen.id, scale: percent); self.saveDisplay(device: { $0.screenId = Int(screen.id); $0.scale = percent }) } }
    func cursor(_ enabled: Bool) { run { try await self.session.display.stream(Fpp.StreamRequest(cursor: CursorPolicy.remoteCursorCaptureWanted(userWantsCursor: enabled))); self.wantsCursor = enabled } }
    func watch(_ enabled: Bool) { watchOnly = enabled; updateGate(); if enabled { run { try await self.session.requestControl(false) } } else { run { try await self.session.requestControl(true) } } }
    func system(_ command: Fpp.SystemCommand) { run { guard self.session.controlReady && self.session.peer.controlHeld else { throw AppFailure("请先获取控制权") }; try await self.session.input.setControl(true); defer { self.updateGate() }; try await self.session.input.command(command) } }
    func clipboardAuto(_ enabled: Bool) { clipboardSync = enabled; run { await self.session.clipboard.setAuto(enabled) } }
    func clipboard(_ pull: Bool) {
        run {
            if pull {
                let received = try await self.session.clipboard.pull()
                if let received { UIPasteboard.general.string = received; self.toast("已拉取远端剪贴板") }
            } else if let text = UIPasteboard.general.string {
                _ = try await self.session.clipboard.offer(text); self.toast("已发送本机剪贴板")
            }
        }
    }
    func ask(_ value: SessionConfirmation) { confirmation = value; updateGate() }
    func cancelConfirmation() { confirmation = nil; updateGate() }
    func confirm() {
        guard let value = confirmation else { return }; confirmation = nil
        run {
            switch value {
            case .disconnect:
                if self.preferences.lockOnExit && self.session.peer.controlHeld { try await self.session.input.setControl(true); try await self.session.input.command(.lock) }
                await self.coordinator.stop(id: self.remote.id)
            case .background: self.coordinator.continueTransfers(id: self.remote.id)
            case .reboot, .shutdown: try await self.repository.power(self.session.hostDeviceId, value == .reboot ? .reboot : .shutdown); self.toast("电源指令已发送")
            case .exclusive(let width, let height): try await self.session.display.addVirtual(width: width, height: height, exclusive: true)
            case .removeDisplay(let id): try await self.session.display.removeDisplay(id)
            }
            self.updateGate()
        }
    }
    deinit { tasks.forEach { $0.cancel() }; messageJob?.cancel() }
}
