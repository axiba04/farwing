import Foundation
import FarwingProtocol
#if canImport(Network) && canImport(Security)
import Network
import Security
import Dispatch

public protocol DirectByteConnection: Sendable {
    func send(_ bytes: Data) async throws
    func readExactly(_ count: Int, timeoutMs: Int) async throws -> Data
    func close()
}

private final class NetworkByteConnection: DirectByteConnection, @unchecked Sendable {
    private let connection: NWConnection
    private let queue: DispatchQueue
    init(host: String, port: UInt16) {
        let queue = DispatchQueue(label: "io.farwing.direct")
        self.queue = queue
        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_min_tls_protocol_version(tls.securityProtocolOptions, .TLSv13)
        sec_protocol_options_set_max_tls_protocol_version(tls.securityProtocolOptions, .TLSv13)
        sec_protocol_options_set_tls_server_name(tls.securityProtocolOptions, "farwing.direct")
        sec_protocol_options_add_tls_application_protocol(tls.securityProtocolOptions, DirectConnectClient.alpn)
        // Only direct uses ephemeral TLS certificates. Identity is authenticated by FWDIRECT2 over this TLS exporter before authorization.
        sec_protocol_options_set_verify_block(tls.securityProtocolOptions, { _, _, complete in complete(true) }, queue)
        let tcp = NWProtocolTCP.Options(); tcp.noDelay = true
        connection = NWConnection(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port)!, using: NWParameters(tls: tls, tcp: tcp))
    }
    func open() async throws -> Data {
        try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data, Error>) in
                let once = OnceContinuation(continuation)
                connection.stateUpdateHandler = { [weak self] state in
                    guard let self else { once.finish(.failure(OperationError.closed)); return }
                    switch state {
                    case .ready:
                        do { once.finish(.success(try self.exporter())) } catch { once.finish(.failure(error)); self.close() }
                    case .failed(let error): once.finish(.failure(error))
                    case .cancelled: once.finish(.failure(CancellationError()))
                    default: break
                    }
                }
                connection.start(queue: queue)
                queue.asyncAfter(deadline: .now() + 10) { [weak self] in if once.finish(.failure(OperationError.timeout)) { self?.close() } }
            }
        }, onCancel: { self.close() })
    }
    private func exporter() throws -> Data {
        guard let tls = connection.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata else { throw WireError.malformed("Missing TLS metadata") }
        let metadata = tls.securityProtocolMetadata
        guard let negotiated = sec_protocol_metadata_get_negotiated_protocol(metadata), String(cString: negotiated) == DirectConnectClient.alpn else { throw WireError.malformed("Farwing direct ALPN negotiation failed") }
        let label = DirectConnectClient.exporterLabel
        let secret = label.withCString { labelPointer in
            sec_protocol_metadata_create_secret(metadata, label.utf8.count, labelPointer, 32)
        }
        guard let secret else { throw WireError.malformed("Farwing TLS exporter unavailable") }
        let dispatchData = secret as DispatchData
        var data = Data()
        dispatchData.enumerateBytes { buffer, _, _ in if let base = buffer.baseAddress { data.append(base, count: buffer.count) } }
        guard data.count == 32 else { throw WireError.malformed("Invalid TLS exporter length") }; return data
    }
    func send(_ bytes: Data) async throws {
        try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                connection.send(content: bytes, completion: .contentProcessed { error in if let error { c.resume(throwing: error) } else { c.resume() } })
            }
        }, onCancel: { self.close() })
    }
    func readExactly(_ count: Int, timeoutMs: Int) async throws -> Data {
        guard count > 0, count <= DirectFrames.maxFrame else { throw WireError.limit("Direct read length") }
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data, Error>) in
                let once = OnceContinuation(continuation)
                connection.receive(minimumIncompleteLength: count, maximumLength: count) { bytes, _, _, error in
                    if let error { once.finish(.failure(error)) }
                    else if let bytes, bytes.count == count { once.finish(.success(bytes)) }
                    else { once.finish(.failure(OperationError.closed)) }
                }
                queue.asyncAfter(deadline: .now() + Double(timeoutMs) / 1000) { [weak self] in if once.finish(.failure(OperationError.timeout)) { self?.close() } }
            }
        }, onCancel: { self.close() })
    }
    func close() { connection.cancel() }
    deinit { connection.cancel() }
}

public final class DirectFrames: Sendable {
    public static let maxFrame = 1_048_576
    private let connection: any DirectByteConnection
    private let reads = AsyncMutex(), writes = AsyncMutex()
    public init(_ connection: any DirectByteConnection) { self.connection = connection }
    public static func encode(_ envelope: RealtimeJSON.Envelope) throws -> Data {
        guard envelope.v == UInt32(PROTOCOL_VERSION), !envelope.type.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw WireError.malformed("Invalid direct envelope") }
        let bytes = try WireJson.encode(envelope)
        guard (1...maxFrame).contains(bytes.count) else { throw WireError.limit("Direct frame") }
        let size = UInt32(bytes.count)
        return Data(stride(from: 24, through: 0, by: -8).map { UInt8(truncatingIfNeeded: size >> $0) }) + bytes
    }
    public static func decodeBody(_ bytes: Data) throws -> RealtimeJSON.Envelope {
        guard (1...maxFrame).contains(bytes.count) else { throw WireError.limit("Direct frame") }
        let frame = try WireJson.decode(RealtimeJSON.Envelope.self, from: bytes)
        guard frame.v == UInt32(PROTOCOL_VERSION), !frame.type.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw WireError.malformed("Invalid direct envelope") }; return frame
    }
    public func send(_ envelope: RealtimeJSON.Envelope) async throws {
        let bytes = try Self.encode(envelope)
        try await writes.withLock { try await self.connection.send(bytes) }
    }
    public func receiveSignal(timeoutMs: Int = 45_000) async throws -> RealtimeJSON.Envelope {
        try await reads.withLock {
            while true {
                let header = try await self.connection.readExactly(4, timeoutMs: timeoutMs)
                let size = header.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
                guard size > 0, size <= Self.maxFrame else { throw WireError.limit("Direct frame length") }
                var frame = try Self.decodeBody(await self.connection.readExactly(Int(size), timeoutMs: timeoutMs))
                if frame.type == RealtimeType.PING { frame.type = RealtimeType.PONG; try await self.send(frame) }
                else if frame.type != RealtimeType.PONG { return frame }
            }
        }
    }
    public func expect<T: Decodable>(_ type: String, as body: T.Type, timeoutMs: Int = 10_000) async throws -> T {
        let frame = try await receiveSignal(timeoutMs: timeoutMs)
        if frame.type == RealtimeType.ERROR { throw FarwingApiException(nil, try frame.body(ErrorBody.self)) }
        guard frame.type == type else { throw WireError.malformed("Unexpected direct message") }
        return try frame.body(body)
    }
}

public struct DirectConnection: Sendable {
    public let host: DirectJSON.DirectHello
    public let authorized: DirectJSON.DirectAuthorized
    public let pakeKey: Data?
    private let connection: any DirectByteConnection
    private let frames: DirectFrames
    init(host: DirectJSON.DirectHello, authorized: DirectJSON.DirectAuthorized, pakeKey: Data?, connection: any DirectByteConnection, frames: DirectFrames) {
        self.host = host; self.authorized = authorized; self.pakeKey = pakeKey; self.connection = connection; self.frames = frames
    }
    public func send(_ envelope: RealtimeJSON.Envelope) async throws { try await frames.send(envelope) }
    public func receive() async throws -> RealtimeJSON.Envelope {
        do { return try await frames.receiveSignal() } catch { close(); throw error }
    }
    public func close() { connection.close() }
}

public struct DirectConnectClient: Sendable {
    public static let defaultPort = 28_890
    public static let alpn = "farwing-direct/2"
    public static let exporterLabel = "EXPORTER-farwing-direct-v2"
    public enum Authorization: Sendable { case deviceKey(method: String = DirectMethod.TRUSTED), accessCode(String), hostConfirmation }
    private let key: FarwingCrypto.DeviceKey
    private let name: String, version: String
    public init(key: FarwingCrypto.DeviceKey, name: String, version: String) { self.key = key; self.name = name; self.version = version }
    public func connect(host: String, port: Int = defaultPort, authorization: Authorization, expectedDeviceId: String? = nil) async throws -> DirectConnection {
        guard !host.isEmpty, let port = UInt16(exactly: port), port > 0 else { throw WireError.malformed("Direct host or port") }
        if let expectedDeviceId, expectedDeviceId.range(of: #"^[a-z2-7]{16}$"#, options: .regularExpression) == nil { throw WireError.malformed("Device ID") }
        let connection = NetworkByteConnection(host: host, port: port)
        do { let ekm = try await connection.open(); return try await authenticate(connection: connection, ekm: ekm, authorization: authorization, expectedDeviceId: expectedDeviceId) }
        catch { connection.close(); throw error }
    }
    /// Injectable byte stream keeps handshake identity/PAKE tests independent of a live TLS server.
    public func authenticate(connection: any DirectByteConnection, ekm: Data, authorization: Authorization, expectedDeviceId: String? = nil) async throws -> DirectConnection {
        do {
            guard ekm.count == 32 else { throw WireError.malformed("TLS exporter length") }
            let frames = DirectFrames(connection)
            let proof = try key.sign(FarwingCrypto.directProofMessage(role: "controller", ekm: ekm))
            try await frames.send(.of(DirectType.HELLO, body: DirectJSON.DirectHello(deviceId: key.deviceId, publicKey: key.publicKey,
                name: name, platform: .ios, version: version, proof: proof)))
            let hello = try await frames.expect(DirectType.HELLO, as: DirectJSON.DirectHello.self)
            guard (try? FarwingCrypto.deviceIdFromPublicKey(hello.publicKey)) == hello.deviceId,
                  expectedDeviceId == nil || expectedDeviceId == hello.deviceId, hello.deviceId != key.deviceId,
                  FarwingCrypto.verify(publicKey: hello.publicKey, message: FarwingCrypto.directProofMessage(role: "host", ekm: ekm), signature: hello.proof)
            else { throw FarwingApiException(nil, ErrorBody(code: "device_mismatch", message: "Farwing direct host identity mismatch")) }
            var shared: Data?
            var decisionTimeout = 10_000
            switch authorization {
            case .deviceKey(let method):
                guard [DirectMethod.OWN, DirectMethod.FRIEND, DirectMethod.TRUSTED].contains(method) else { throw WireError.malformed("Direct auth method") }
                try await frames.send(.of(DirectType.AUTH, body: DirectJSON.DirectAuth(method: method)))
            case .accessCode(let code): shared = try await authenticatePake(frames, ekm: ekm, code: code); decisionTimeout = 70_000
            case .hostConfirmation: shared = try await authenticatePake(frames, ekm: ekm, code: nil); decisionTimeout = 70_000
            }
            let authorized = try await frames.expect(DirectType.AUTHORIZED, as: DirectJSON.DirectAuthorized.self, timeoutMs: decisionTimeout)
            return DirectConnection(host: hello, authorized: authorized, pakeKey: shared, connection: connection, frames: frames)
        } catch { connection.close(); throw error }
    }
    private func authenticatePake(_ frames: DirectFrames, ekm: Data, code: String?) async throws -> Data? {
        let states = code.map { value in (0..<Spake2.assistPakeSlots).map { _ in Spake2.start(value) } } ?? []
        try await frames.send(.of(DirectType.PAKE, body: DirectJSON.DirectPake(kind: DirectPakeKind.ASSIST, messages: states.map { $0.encodedMessage() })))
        let reply = try await frames.expect(DirectType.PAKE, as: DirectJSON.DirectPake.self)
        guard reply.kind == DirectPakeKind.ASSIST else { throw WireError.malformed("Direct PAKE kind") }
        if states.isEmpty && reply.confirmation && reply.messages.isEmpty && reply.confirm.isEmpty { return nil }
        for i in states.indices where reply.messages.indices.contains(i) && reply.confirm.indices.contains(i) {
            guard let key = try? states[i].finish(reply.messages[i]), FarwingCrypto.directConfirmMatches(key: key, role: "host", ekm: ekm, received: reply.confirm[i]) else { continue }
            try await frames.send(.of(DirectType.CONFIRM, body: DirectJSON.DirectConfirm(confirm: FarwingCrypto.directConfirm(key: key, role: "controller", ekm: ekm))))
            return key
        }
        throw FarwingApiException(nil, ErrorBody(code: "assist_code_invalid", message: "Farwing direct key confirmation failed"))
    }
}
#endif
