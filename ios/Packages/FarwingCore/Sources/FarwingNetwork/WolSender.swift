import Foundation
import FarwingProtocol
#if canImport(Darwin)
import Darwin
#endif

public enum WolSender {
    public static let defaultPort = 9
    public static func magicPacket(_ mac: String) throws -> Data {
        guard mac.range(of: #"(?i)^([0-9a-f]{12}|[0-9a-f]{2}(:[0-9a-f]{2}){5}|[0-9a-f]{2}(-[0-9a-f]{2}){5})$"#, options: .regularExpression) != nil else { throw WireError.malformed("Invalid MAC address") }
        return try magicPacket(FarwingCrypto.unhex(mac.replacingOccurrences(of: ":", with: "").replacingOccurrences(of: "-", with: "")))
    }
    public static func magicPacket(_ mac: Data) throws -> Data {
        guard mac.count == 6 else { throw WireError.malformed("MAC address must have six bytes") }
        return (0..<16).reduce(Data(repeating: 255, count: 6)) { bytes, _ in bytes + mac }
    }
    public static func subnetBroadcast(ip: String, mask: String) throws -> String {
        let address = try ipv4(ip), netmask = try ipv4(mask), host = ~netmask
        guard host & (host &+ 1) == 0, host >= 3 else { throw WireError.malformed("Invalid IPv4 broadcast mask") }
        let value = address | host
        return stride(from: 24, through: 0, by: -8).map { String((value >> $0) & 255) }.joined(separator: ".")
    }
    public static func ipv4(_ text: String) throws -> UInt32 {
        let parts = text.components(separatedBy: ".")
        guard parts.count == 4 else { throw WireError.malformed("Expected IPv4 address") }
        return try parts.reduce(UInt32(0)) { value, part in
            guard (1...3).contains(part.utf8.count), part.utf8.allSatisfy({ (48...57).contains($0) }), let n = UInt32(part), n <= 255 else { throw WireError.malformed("Invalid IPv4 address") }
            return (value << 8) | n
        }
    }
    #if canImport(Darwin)
    public static func wake(_ target: API.WolTarget, port: Int = defaultPort) async throws {
        try await send(magicPacket(target.mac), subnet: subnetBroadcast(ip: target.innerIp, mask: target.subnetMask), port: port)
    }
    public static func send(_ packet: Data, subnet: String? = nil, port: Int = defaultPort) async throws {
        guard packet.count == 102, (1...65535).contains(port) else { throw WireError.malformed("Wake-on-LAN packet or port") }
        let task = Task.detached {
            let socket = try DatagramSocket()
            defer { socket.close() }
            var success = false
            for destination in Set([subnet, "255.255.255.255"].compactMap { $0 }) {
                try Task.checkCancellation()
                if (try? socket.send(packet, to: destination, port: port)) != nil { success = true }
            }
            guard success else { throw OperationError.unavailable }
        }
        try await withTaskCancellationHandler(operation: { try await task.value }, onCancel: { task.cancel() })
    }
    #endif
}

#if canImport(Darwin)
final class DatagramSocket {
    private var fd: Int32
    init(source: String? = nil) throws {
        let sourceAddress = try source.map { try WolSender.ipv4($0).bigEndian } ?? INADDR_ANY
        fd = Darwin.socket(AF_INET, SOCK_DGRAM, Int32(IPPROTO_UDP))
        guard fd >= 0 else { throw OperationError.unavailable }
        var enabled: Int32 = 1
        var ttl: UInt8 = 1
        guard setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &enabled, socklen_t(MemoryLayout.size(ofValue: enabled))) == 0,
              setsockopt(fd, Int32(IPPROTO_IP), IP_MULTICAST_TTL, &ttl, socklen_t(MemoryLayout.size(ofValue: ttl))) == 0 else { close(); throw OperationError.unavailable }
        var address = sockaddr_in(); address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size); address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = sourceAddress
        let status = withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
        guard status == 0 else { close(); throw OperationError.unavailable }
        if source != nil {
            var route = address.sin_addr
            guard setsockopt(fd, Int32(IPPROTO_IP), IP_MULTICAST_IF, &route, socklen_t(MemoryLayout<in_addr>.size)) == 0 else { close(); throw OperationError.unavailable }
        }
    }
    func send(_ data: Data, to host: String, port: Int) throws {
        var address = sockaddr_in(); address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size); address.sin_family = sa_family_t(AF_INET)
        address.sin_port = UInt16(port).bigEndian; address.sin_addr.s_addr = try WolSender.ipv4(host).bigEndian
        let sent = data.withUnsafeBytes { bytes in withUnsafePointer(to: &address) { addr in
            addr.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.sendto(fd, bytes.baseAddress, bytes.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        } }
        guard sent == data.count else { throw OperationError.unavailable }
    }
    func receive(maxBytes: Int, timeoutMs: Int) throws -> (Data, String)? {
        var timeout = timeval(tv_sec: timeoutMs / 1000, tv_usec: __darwin_suseconds_t((timeoutMs % 1000) * 1000))
        guard setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size)) == 0 else { throw OperationError.unavailable }
        var address = sockaddr_in(), size = socklen_t(MemoryLayout<sockaddr_in>.size)
        var bytes = [UInt8](repeating: 0, count: maxBytes)
        let received = bytes.withUnsafeMutableBytes { data in withUnsafeMutablePointer(to: &address) { addr in
            addr.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.recvfrom(fd, data.baseAddress, data.count, 0, $0, &size) }
        } }
        if received < 0 { if errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR { return nil }; throw OperationError.unavailable }
        let ip = UInt32(bigEndian: address.sin_addr.s_addr)
        let host = stride(from: 24, through: 0, by: -8).map { String((ip >> $0) & 255) }.joined(separator: ".")
        return (Data(bytes.prefix(received)), host)
    }
    func close() { if fd >= 0 { Darwin.close(fd); fd = -1 } }
    deinit { close() }
}
#endif
