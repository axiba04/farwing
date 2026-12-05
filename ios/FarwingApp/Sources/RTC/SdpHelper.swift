import Foundation
import FarwingProtocol

enum SdpHelper {
    static func lines(_ sdp: String) -> [String] { sdp.components(separatedBy: "\n").map { $0.hasSuffix("\r") ? String($0.dropLast()) : $0 } }
    static func fingerprints(_ sdp: String) -> [String] {
        Array(Set(lines(sdp).filter { $0.hasPrefix("a=fingerprint:") }.map { String($0.dropFirst(14)).trimmingCharacters(in: .whitespaces).lowercased() })).sorted()
    }
    static func sessionAttribute(_ sdp: String, _ attribute: String) -> String? {
        let values = lines(sdp).prefix { !$0.hasPrefix("m=") }.filter { $0.hasPrefix("a=\(attribute):") }
        return values.count == 1 ? String(values[0].dropFirst(attribute.count + 3)) : nil
    }
    static func insert(_ sdp: String, _ attribute: String) throws -> String {
        guard !attribute.contains("\n"), !attribute.contains("\r") else { throw WireError.malformed("SDP attribute") }
        var all = lines(sdp); all.insert(attribute, at: all.firstIndex(where: { $0.hasPrefix("m=") }) ?? all.count)
        return all.joined(separator: sdp.contains("\r\n") ? "\r\n" : "\n")
    }
    static func verifyIdentity(deviceId: String, publicKey: String, expected: String? = nil) throws {
        guard !deviceId.isEmpty, expected == nil || expected == deviceId, (try? FarwingCrypto.deviceIdFromPublicKey(publicKey)) == deviceId else { throw AppFailure("远端设备身份校验失败") }
    }
    static func signed(_ sdp: String, key: FarwingCrypto.DeviceKey, sid: String, attempt: String, pake: Data?) throws -> String {
        let prints = fingerprints(sdp)
        guard sdp.utf8.count <= Limits.MAX_SDP_BYTES, !prints.isEmpty,
              !lines(sdp).contains(where: { line in ["identity", "pake", "nat"].contains { line.hasPrefix("a=x-farwing-\($0):") } }) else { throw WireError.malformed("Invalid local SDP") }
        var result = try insert(sdp, "a=x-farwing-identity:" + key.sign(FarwingCrypto.dtlsIdentityMessage(sessionId: sid, attemptId: attempt, role: "controller", fingerprints: prints)))
        if let pake { result = try insert(result, "a=x-farwing-pake:" + FarwingCrypto.pakeBinding(key: pake, sessionId: sid, role: "controller", fingerprints: prints)) }
        return try insert(result, "a=x-farwing-nat:mapping=unknown;filtering=unknown;delta=0;punch=off")
    }
    static func verify(_ sdp: String, publicKey: String, sid: String, attempt: String, pake: Data?) throws {
        let prints = fingerprints(sdp)
        guard sdp.utf8.count <= Limits.MAX_SDP_BYTES, !prints.isEmpty, let signature = sessionAttribute(sdp, "x-farwing-identity"),
              FarwingCrypto.verify(publicKey: publicKey, message: FarwingCrypto.dtlsIdentityMessage(sessionId: sid, attemptId: attempt, role: "host", fingerprints: prints), signature: signature) else { throw AppFailure("远端 DTLS 身份校验失败") }
        if let pake {
            let expected = FarwingCrypto.pakeBinding(key: pake, sessionId: sid, role: "host", fingerprints: prints)
            guard let actual = sessionAttribute(sdp, "x-farwing-pake"), actual.utf8.count == expected.utf8.count,
                  zip(actual.utf8, expected.utf8).reduce(UInt8(0), { $0 | ($1.0 ^ $1.1) }) == 0 else { throw AppFailure("远端访问码绑定校验失败") }
        }
    }
    static func sections(_ sdp: String) -> [[String]] {
        var result: [[String]] = []
        for line in lines(sdp) { if line.hasPrefix("m=") || result.isEmpty { result.append([]) }; result[result.count - 1].append(line) }; return result
    }
    static func mapMedia(_ sdp: String, _ transform: ([String]) throws -> [String]) rethrows -> String {
        try sections(sdp).flatMap(transform).joined(separator: sdp.contains("\r\n") ? "\r\n" : "\n")
    }
    static func opusStereo(_ sdp: String) -> String {
        mapMedia(sdp) { section in
            guard section.first?.hasPrefix("m=audio ") == true else { return section }
            var result = section
            for line in section where line.hasPrefix("a=rtpmap:") && line.lowercased().contains("opus/48000/2") {
                let payload = line.dropFirst(9).prefix { $0 != " " }, prefix = "a=fmtp:\(payload) "
                let index = result.firstIndex { $0.hasPrefix(prefix) }
                var parts = index.map { String(result[$0].dropFirst(prefix.count)).components(separatedBy: ";").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.hasPrefix("stereo=") && !$0.hasPrefix("sprop-stereo=") && !$0.isEmpty } } ?? []
                parts += ["stereo=1", "sprop-stereo=1"]
                let value = prefix + parts.joined(separator: ";")
                if let index { result[index] = value } else { result.append(value) }
            }; return result
        }
    }
    static func withoutAv1Level(_ sdp: String) -> String {
        mapMedia(sdp) { section in
            let av1 = Set(section.filter { $0.hasPrefix("a=rtpmap:") && $0.uppercased().contains(" AV1/") }.map { String($0.dropFirst(9).prefix { $0 != " " }) })
            return section.map { line in
                guard line.hasPrefix("a=fmtp:"), let space = line.firstIndex(of: " "), av1.contains(String(line[line.index(line.startIndex, offsetBy: 7)..<space])) else { return line }
                return String(line[...space]) + line[line.index(after: space)...].components(separatedBy: ";").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("level-idx=") }.joined(separator: ";")
            }
        }
    }
    static func filterVideoOffer(_ sdp: String, allowed: Set<String>) throws -> String {
        try mapMedia(sdp) { section in
            guard let first = section.first, first.hasPrefix("m=video "), !first.hasPrefix("m=video 0 ") else { return section }
            var keep = Set<String>(), rtx = Set<String>()
            for line in section where line.hasPrefix("a=rtpmap:") {
                let parts = line.dropFirst(9).split(separator: " ")
                guard parts.count == 2 else { continue }
                let codec = String(parts[1].split(separator: "/")[0]).uppercased()
                let prefix = "a=fmtp:\(parts[0]) "
                let format = section.first { $0.hasPrefix(prefix) }.map { String($0.dropFirst(prefix.count)) } ?? ""
                let parameters = Dictionary(format.components(separatedBy: ";").compactMap { parameter -> (String, String)? in
                    let pair = parameter.trimmingCharacters(in: .whitespaces).split(separator: "=", maxSplits: 1)
                    return pair.count == 2 ? (String(pair[0]), String(pair[1])) : nil
                }, uniquingKeysWith: { _, last in last })
                if allowed.contains(codec), DecoderCapabilities.receiveCodec(codec, parameters: parameters) != nil { keep.insert(String(parts[0])) }
                if codec == "RTX" { rtx.insert(String(parts[0])) }
            }
            guard !keep.isEmpty else { throw AppFailure("没有可用的视频解码器") }
            for line in section where line.hasPrefix("a=fmtp:") {
                let pieces = line.dropFirst(7).split(separator: " ", maxSplits: 1)
                guard pieces.count == 2, rtx.contains(String(pieces[0])) else { continue }
                let apt = pieces[1].components(separatedBy: ";").map { $0.trimmingCharacters(in: .whitespaces) }.first { $0.hasPrefix("apt=") }.map { String($0.dropFirst(4)) }
                if let apt, keep.contains(apt) { keep.insert(String(pieces[0])) }
            }
            let fields = first.split(separator: " ").map(String.init)
            return [fields.prefix(3).joined(separator: " ") + " " + fields.dropFirst(3).filter { keep.contains($0) }.joined(separator: " ")] + section.dropFirst().filter { line in
                for prefix in ["a=rtpmap:", "a=fmtp:", "a=rtcp-fb:"] where line.hasPrefix(prefix) {
                    let pt = String(line.dropFirst(prefix.count).prefix { $0 != " " }); return pt == "*" || keep.contains(pt)
                }; return true
            }
        }
    }
    static func videoTracks(_ sdp: String) -> [String: Int] {
        var result: [String: Int] = [:]
        for section in sections(sdp) where section.first?.hasPrefix("m=video ") == true {
            guard let mid = section.first(where: { $0.hasPrefix("a=mid:") }).map({ String($0.dropFirst(6)).trimmingCharacters(in: .whitespaces) }) else { continue }
            let joined = section.joined(separator: "\n"), pattern = #"(?:^a=msid:(?:\S+\s+)?|\smsid:(?:\S+\s+)?)video_(\d+)"#
            if let regex = try? NSRegularExpression(pattern: pattern, options: .anchorsMatchLines), let match = regex.firstMatch(in: joined, range: NSRange(joined.startIndex..., in: joined)), let range = Range(match.range(at: 1), in: joined), let track = Int(joined[range]) { result[mid] = track }
        }; return result
    }
    static func ufrag(_ sdp: String) -> String? { lines(sdp).first { $0.hasPrefix("a=ice-ufrag:") }.map { String($0.dropFirst(12)) } }
    static func audioHasSsrc(_ sdp: String) -> Bool { sections(sdp).first { $0.first?.hasPrefix("m=audio ") == true }?.contains { $0.hasPrefix("a=ssrc:") } == true }
    static func canTrickle(_ candidate: RealtimeJSON.Candidate, localUfrag: String?, relayOnly: Bool) -> Bool {
        (candidate.usernameFragment == nil || candidate.usernameFragment == localUfrag) && (!relayOnly || candidate.candidate.contains(" typ relay "))
    }
}
