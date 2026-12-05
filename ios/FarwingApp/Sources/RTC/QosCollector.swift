import Foundation
import CoreFoundation
import Network
import WebRTC
import FarwingProtocol
import FarwingSessionCore

final class QosCollector: @unchecked Sendable {
    private let lock = NSLock(), monitor = NWPathMonitor()
    private var connection: RTCPeerConnection?, mid: String?, mobile = false
    private var rendered: Int64?
    init() {
        monitor.pathUpdateHandler = { [weak self] path in self?.setMobile(path.usesInterfaceType(.cellular)) }
        monitor.start(queue: DispatchQueue(label: "io.farwing.qos.path"))
    }
    deinit { monitor.cancel() }
    func bind(_ peer: RTCPeerConnection?) { lock.lock(); connection = peer; lock.unlock() }
    func activeMid(_ mid: String?) { lock.lock(); self.mid = mid; lock.unlock() }
    func renderedFrames(_ count: Int64?) { lock.lock(); rendered = count; lock.unlock() }
    func snapshotContext() -> (String?, Int64?, Bool) { lock.lock(); defer { lock.unlock() }; return (mid, rendered, mobile) }
    private func setMobile(_ value: Bool) { lock.lock(); mobile = value; lock.unlock() }
    private func peer() -> RTCPeerConnection? { lock.lock(); defer { lock.unlock() }; return connection }
    func sample() async throws -> StatsSample? {
        guard let peer = peer() else { return nil }
        return try await rtcAwait { done in peer.statistics { report in
            done(.success(StatsSample(timestampUs: report.timestamp_us, values: report.statistics.values.map { stat in
                StatsValue(id: stat.id, type: stat.type, members: stat.values.compactMapValues(Self.json))
            })))
        } }
    }
    static func json(_ value: NSObject) -> JSONValue? {
        if let number = value as? NSNumber { return CFGetTypeID(number) == CFBooleanGetTypeID() ? .bool(number.boolValue) : .number(number.stringValue) }
        if let string = value as? NSString { return .string(string as String) }
        if let array = value as? [NSObject] { return .array(array.compactMap(json)) }
        if let object = value as? [String: NSObject] { return .object(object.compactMapValues(json)) }
        return nil
    }
}
