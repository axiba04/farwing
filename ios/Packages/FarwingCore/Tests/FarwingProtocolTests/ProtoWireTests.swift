import XCTest
import Foundation
@testable import FarwingProtocol

final class ProtoWireTests: XCTestCase {
    func testFrameGoldenAndVersionBoundaries() throws {
        let frame = FppFrame(.input,Fpp.InputMessage(kind: .text(.init(value: "A"))),requestId: 0x01020304)
        XCTAssertEqual(try FarwingCrypto.hex(frame.encode()),"465702000101010203044a030a0141")
        XCTAssertEqual(try FppFrame.decode(frame.encode()),frame)
        var wrong = try frame.encode(); wrong[2] = 3; XCTAssertThrowsError(try FppFrame.decode(wrong))
        XCTAssertThrowsError(try FppFrame.decode(Data(repeating: 0,count: 9)))
        XCTAssertTrue(Fpp.Hello.local(clientVersion: "1",features: [:]).compatible)
        XCTAssertFalse(Fpp.Hello(protocolVersion: 2,minProtocolVersion: 2).compatible)
    }
    func testInterleavedFragmentationAndLimits() throws {
        let a = FppFrame(type: FrameType.file.rawValue,requestId: 7,body: Data(repeating: 0x21,count: 200_000))
        let b = FppFrame(type: FrameType.clipboard.rawValue,flags: FppFlags.RESPONSE,requestId: 7,body: Data(repeating: 0x42,count: 140_000))
        let aa = try a.encodeFragments(), bb = try b.encodeFragments(), reassembly = FppReassembly()
        var results: [FppFrame] = []
        for i in 0..<max(aa.count,bb.count) { for parts in [aa,bb] where i < parts.count { if let ready = try reassembly.push(FppFrame.decode(parts[i])) { results.append(ready) } } }
        XCTAssertTrue(results.contains(a)); XCTAssertTrue(results.contains(b)); XCTAssertEqual(results.count,2)
        XCTAssertThrowsError(try FppFrame(type: FrameType.file.rawValue,body: a.body).encodeFragments())
        let bounded = FppReassembly(maxBytes: 10)
        XCTAssertNil(try bounded.push(.init(type: 1,flags: FppFlags.MORE,requestId: 1,body: Data(repeating: 1,count: 8))))
        XCTAssertThrowsError(try bounded.push(.init(type: 1,requestId: 1,body: Data(repeating: 1,count: 3))))
        XCTAssertNotNil(try bounded.push(.init(type: 1,requestId: 1,body: Data([1]))))
        bounded.clear()
    }
    func testOneofLastWinsMergesAndExplicitZero() throws {
        let first = Fpp.InputMessage(kind: .key(.init(usage: 7))).encode()
        let second = Fpp.InputMessage(kind: .key(.init(down: true))).encode()
        XCTAssertEqual(try Fpp.InputMessage.decode(first+second).kind,.key(.init(usage: 7,down: true)))
        let other = Fpp.InputMessage(kind: .heartbeat(.init())).encode()
        XCTAssertEqual(try Fpp.InputMessage.decode(first+other+second).kind,.key(.init(down: true)))
        let zero = Fpp.InputMessage(kind: .systemCommand(0)); XCTAssertEqual(zero.encode(),Data([0x38,0])); XCTAssertEqual(try Fpp.InputMessage.decode(zero.encode()),zero)
        XCTAssertEqual(try Fpp.InputMessage.decode(Data([0x58,1])).kind,nil)
        XCTAssertEqual(try Fpp.MouseAbsolute.decode(Data([8,0])).screenId,0)
        XCTAssertNil(try Fpp.MouseAbsolute.decode(Data()).screenId)
    }
    func testMalformedVarintsLengthsAndPackedCompatibility() throws {
        for bytes in [[UInt8](repeating: 0x80,count: 11),[0],[0x0a,0xff,0xff,0xff,0xff,0x7f],[0x0f],[0x08,0x80]] { XCTAssertThrowsError(try ProtoFields(Data(bytes))) }
        var packed = ProtoWriter(); packed.packedUInt32(1,[1,300]); packed.uint32(1,7)
        let fields = try ProtoFields(packed.finish()); XCTAssertEqual(try fields.packedUInt32(1),[1,300,7])
        var float = ProtoWriter(); float.float(1,-0); XCTAssertEqual(float.finish(),Data())
        XCTAssertThrowsError(try Fpp.Text.decode(Data([0x0a,1,0xff])))
    }
    func testUtf8ChunksNeverSplitEmojiAndEnforceByteLimit() throws {
        let text = String(repeating: "中文🙂a",count: 600), chunks = try chunkUtf8ByCodePoints(text)
        XCTAssertEqual(chunks.joined(),text); XCTAssertTrue(chunks.allSatisfy { $0.utf8.count <= 2048 }); XCTAssertGreaterThan(chunks.count,1)
        XCTAssertEqual(try chunkUtf8ByCodePoints(""),[])
        XCTAssertThrowsError(try chunkUtf8ByCodePoints("🙂",maxBytes: 3))
    }
}
