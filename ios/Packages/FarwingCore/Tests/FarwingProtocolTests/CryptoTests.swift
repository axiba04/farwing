import XCTest
import Foundation
@testable import FarwingProtocol

final class CryptoTests: XCTestCase {
    func testEd25519Rfc8032AndAndroidDeviceId() throws {
        let seed = try FarwingCrypto.unhex("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60")
        let key = try FarwingCrypto.DeviceKey.fromSeed(seed)
        XCTAssertEqual(key.seed(),seed)
        XCTAssertEqual(try FarwingCrypto.decodeBase64Url(key.publicKey),try FarwingCrypto.unhex("d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"))
        XCTAssertEqual(key.deviceId,"eh7ddx5bksrgcytl")
        let rfc8032 = try FarwingCrypto.unhex("e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b")
        XCTAssertTrue(FarwingCrypto.verify(publicKey: key.publicKey,message: Data(),signature: FarwingCrypto.base64Url(rfc8032)))
        let signature = try key.sign(Data())
        XCTAssertEqual(try FarwingCrypto.decodeBase64Url(signature).count,64)
        XCTAssertTrue(FarwingCrypto.verify(publicKey: key.publicKey,message: Data(),signature: signature))
        XCTAssertFalse(FarwingCrypto.verify(publicKey: key.publicKey,message: Data([1]),signature: signature))
        XCTAssertFalse(FarwingCrypto.verify(publicKey: key.publicKey,message: Data(),signature: signature+"="))
        var invalid = try FarwingCrypto.decodeBase64Url(signature); invalid.replaceSubrange(32..<64,with: Data(repeating: 255,count: 32))
        XCTAssertFalse(FarwingCrypto.verify(publicKey: key.publicKey,message: Data(),signature: FarwingCrypto.base64Url(invalid)))
        XCTAssertFalse(FarwingCrypto.verify(publicKey: FarwingCrypto.base64Url(Data([1])+Data(repeating: 0,count: 31)),message: Data(),signature: signature))
        let generated = FarwingCrypto.DeviceKey.generate(); XCTAssertEqual(try FarwingCrypto.DeviceKey.fromSeed(generated.seed()).deviceId,generated.deviceId)
        XCTAssertThrowsError(try FarwingCrypto.DeviceKey.fromSeed(Data()))
    }
    func testCanonicalBase64HashAndSigningDomains() throws {
        for bad in ["AA=","AA==","AB","a"," AA","+/8"] { XCTAssertThrowsError(try FarwingCrypto.decodeBase64Url(bad),bad) }
        XCTAssertEqual(try FarwingCrypto.decodeBase64Url(""),Data())
        XCTAssertEqual(FarwingCrypto.hex(FarwingCrypto.sha256(Data("abc".utf8))),"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        XCTAssertEqual(String(decoding: FarwingCrypto.initProofMessage(publicKey: "key",timestampMs: 123),as: UTF8.self),"FWINIT2\nkey\n123")
        XCTAssertEqual(String(decoding: FarwingCrypto.requestMessage(method: "post",pathAndQuery: "/api/v2/devices?q=x%20y",timestampMs: 123,body: Data("{}".utf8)),as: UTF8.self),"FWREQ2\nPOST\n/api/v2/devices?q=x%20y\n123\n44136fa355b3678a1146ad16f7e8649e94fb4fc21fe77e8310c060f61caaff8a")
        XCTAssertEqual(String(decoding: FarwingCrypto.dtlsIdentityMessage(sessionId: "s",attemptId: "a",role: "host",fingerprints: [" B ","a","b"]),as: UTF8.self),"FWDTLS2\ns\na\nhost\na,b")
        XCTAssertEqual(String(decoding: FarwingCrypto.directProofMessage(role: "controller",ekm: Data([1,255])),as: UTF8.self),"FWDIRECT2\ncontroller\n01ff")
        let announce = DirectJSON.LanAnnounce(name: "设备",platform: .android,port: 28890,nonce: "n",sig: "ignored")
        XCTAssertEqual(String(decoding: try FarwingCrypto.lanAnnounceSigningBytes(announce),as: UTF8.self),"FWLAN2\n{\"device_id\":\"\",\"methods\":[],\"name\":\"设备\",\"nonce\":\"n\",\"platform\":\"android\",\"port\":28890,\"public_key\":\"\",\"t\":\"farwing.lan.announce\",\"ts\":0,\"udp_port\":0,\"v\":3,\"version\":\"\"}")
        XCTAssertEqual(try JSONValue.object(["z":.array([.object(["b":.number("1"),"a":.string("\n")])]),"a":.bool(true)]).canonical(),"{\"a\":true,\"z\":[{\"a\":\"\\n\",\"b\":1}]}")
    }
    func testSpake2RustWebAndroidVector() throws {
        let state = try Spake2.withScalar(code: "482913",scalarBigEndian: FarwingCrypto.unhex("0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"))
        XCTAssertEqual(state.encodedMessage(),"U4RCiD16QgoSMF34IPdk6PYCBsia85_hIh_OJpMPmv5p")
        let key = try state.finish("U8Kq0pVhBFX6QktIjZNGSzxYbpJ8oK4xRCupkwHY8WKI")
        XCTAssertEqual(FarwingCrypto.base64Url(key),"OVob4vdKGQYucySrjvB4H8Wxedt2WKtLRTQWYJGg-2U")
        let confirm = Spake2.keyConfirm(key: key,role: "host",requestId: "rid-1")
        XCTAssertEqual(confirm,"7QMHMxmjXSMCjVbFGmKfNxX1o-KDYa9WaZhYSuPD2CY")
        XCTAssertTrue(Spake2.keyConfirmMatches(key: key,role: "host",requestId: "rid-1",received: confirm))
        XCTAssertFalse(Spake2.keyConfirmMatches(key: key,role: "controller",requestId: "rid-1",received: confirm))
        XCTAssertEqual(FarwingCrypto.pakeBinding(key: key,sessionId: "sid-1",role: "controller",fingerprints: ["sha-256 aa:bb:cc","SHA-256 01:02:03"]),"s_mT6uIBV6pxxMfldrugsckkBGVxGRnGWeF7qI11n2I")
        XCTAssertThrowsError(try state.finish(Data()))
    }
    func testSignedJsonRetainsNumberSpellingAndNestedKeyOrder() throws {
        let raw = Data(#"{"z":1.0,"b":1e+3,"a":{"y":18446744073709551615,"x":-0}}"#.utf8)
        let parsed = try WireJson.decode(JSONValue.self,from: raw)
        XCTAssertEqual(try parsed.canonical(),#"{"a":{"x":-0,"y":18446744073709551615},"b":1e+3,"z":1.0}"#)
        XCTAssertEqual(try WireJson.decode(JSONValue.self,from: WireJson.encode(parsed)),parsed)
        // Kotlin JsonPrimitive retains unknown numeric fields without converting to Double.
        XCTAssertEqual(try JSONValue.parse(Data("1e400".utf8)).canonical(),"1e400")
        for bad in ["[1,]","{\"x\":01}","true false","{\"x\":NaN}"] { XCTAssertThrowsError(try JSONValue.parse(Data(bad.utf8))) }
    }
    func testSymmetricSpakeAndWrongPassword() throws {
        let a = Spake2.start("设备"), b = Spake2.start("设备"), am = a.message(), bm = b.message()
        let key = try a.finish(bm); XCTAssertEqual(key,try b.finish(am))
        let wrongA = Spake2.start("code-1"), wrongB = Spake2.start("code-2"), wa = wrongA.message(), wb = wrongB.message()
        let first = try wrongA.finish(wb), second = try wrongB.finish(wa)
        XCTAssertFalse(Spake2.keyConfirmMatches(key: second,role: "host",requestId: "r",received: Spake2.keyConfirm(key: first,role: "host",requestId: "r")))
        let ekm = Data(repeating: 12,count: 32), confirm = FarwingCrypto.directConfirm(key: key,role: "host",ekm: ekm)
        XCTAssertTrue(FarwingCrypto.directConfirmMatches(key: key,role: "host",ekm: ekm,received: confirm))
        XCTAssertFalse(FarwingCrypto.directConfirmMatches(key: key,role: "host",ekm: Data(repeating: 0,count: 32),received: confirm))
        for message in [Data(repeating: 0,count: 32),Data(repeating: 0,count: 33),Data([0x53])+Data(repeating: 255,count: 32)] { XCTAssertThrowsError(try Spake2.start("x").finish(message)) }
        XCTAssertThrowsError(try Spake2.withScalar(code: "x",scalarBigEndian: Data([0])))
    }
}
