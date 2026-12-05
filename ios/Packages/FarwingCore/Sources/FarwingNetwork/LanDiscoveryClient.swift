import Foundation
import Dispatch
import FarwingProtocol
#if canImport(Darwin)
import Darwin
#endif

public enum LanDiscoveryClient {
    public static let group = "239.255.70.87", port = 28_889, maxDatagram = 1_200
    public struct Device: Equatable, Sendable {
        public let address: String
        public let port: Int
        public let announce: DirectJSON.LanAnnounce
        public init(address: String, port: Int, announce: DirectJSON.LanAnnounce) {
            self.address = address; self.port = port; self.announce = announce
        }
    }
    public static func verify(_ bytes: Data, expectedNonce: String) -> DirectJSON.LanAnnounce? {
        guard (1...maxDatagram).contains(bytes.count), !expectedNonce.isEmpty else { return nil }
        do {
            guard case .object(let raw) = try WireJson.decode(JSONValue.self, from: bytes),
                  let key = raw["public_key"]?.stringValue, let sig = raw["sig"]?.stringValue,
                  raw["nonce"]?.stringValue == expectedNonce, raw["device_id"]?.stringValue == (try FarwingCrypto.deviceIdFromPublicKey(key)),
                  FarwingCrypto.verify(publicKey: key, message: try FarwingCrypto.lanAnnounceSigningBytes(raw), signature: sig) else { return nil }
            let value = try WireJson.decode(DirectJSON.LanAnnounce.self, from: bytes)
            guard value.t == "farwing.lan.announce", value.v == UInt32(PROTOCOL_VERSION), value.nonce == expectedNonce,
                  (1...65535).contains(value.port), (0...65535).contains(value.udpPort) else { return nil }
            return value
        } catch { return nil }
    }
    #if canImport(Darwin)
    public static func discover(waitMs: Int = 1_500, interfaceName: String? = nil) async throws -> [Device] {
        guard waitMs > 0 else { throw WireError.malformed("Discovery deadline") }
        let worker = Task.detached { try scan(waitMs: waitMs, interfaceName: interfaceName) }
        return try await withTaskCancellationHandler(operation: { try await worker.value }, onCancel: { worker.cancel() })
    }
    private static func scan(waitMs: Int, interfaceName: String?) throws -> [Device] {
        let query = DirectJSON.LanQuery(nonce: UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased())
        let bytes = try WireJson.encode(query), interfaces = interfaceAddresses(name: interfaceName)
        if interfaceName != nil && interfaces.isEmpty { throw OperationError.unavailable }
        let socket = try DatagramSocket(source: interfaceName == nil ? nil : interfaces.first?.0)
        defer { socket.close() }
        let destinations = Set([group, "255.255.255.255"] + interfaces.map { $0.1 })
        func sendQueries() throws {
            var sent = false
            for address in destinations { if (try? socket.send(bytes, to: address, port: port)) != nil { sent = true } }
            guard sent else { throw OperationError.unavailable }
        }
        let start = DispatchTime.now().uptimeNanoseconds, duration = UInt64(waitMs) * 1_000_000
        var resent = false, found: [Device] = [], seen = Set<String>()
        try sendQueries()
        while DispatchTime.now().uptimeNanoseconds - start < duration {
            try Task.checkCancellation()
            let elapsed = DispatchTime.now().uptimeNanoseconds - start
            if !resent && elapsed >= duration / 2 { try sendQueries(); resent = true }
            if let (data, address) = try socket.receive(maxBytes: maxDatagram + 1, timeoutMs: 100),
               let announce = verify(data, expectedNonce: query.nonce), seen.insert(announce.deviceId).inserted {
                found.append(Device(address: address, port: announce.port, announce: announce))
            }
        }
        return found
    }
    private static func interfaceAddresses(name: String?) -> [(String, String)] {
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0 else { return [] }
        defer { freeifaddrs(head) }
        var result: [(String,String)] = [], cursor = head
        while let current = cursor {
            let value = current.pointee; cursor = value.ifa_next
            guard name == nil || String(cString: value.ifa_name) == name, value.ifa_flags & UInt32(IFF_UP) != 0,
                  let address = value.ifa_addr, address.pointee.sa_family == sa_family_t(AF_INET), let mask = value.ifa_netmask else { continue }
            let ip = address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { UInt32(bigEndian: $0.pointee.sin_addr.s_addr) }
            let bits = mask.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { UInt32(bigEndian: $0.pointee.sin_addr.s_addr) }
            func dotted(_ v: UInt32) -> String { stride(from: 24, through: 0, by: -8).map { String((v >> $0) & 255) }.joined(separator: ".") }
            result.append((dotted(ip), dotted(ip | ~bits)))
        }
        return result
    }
    #endif
}
