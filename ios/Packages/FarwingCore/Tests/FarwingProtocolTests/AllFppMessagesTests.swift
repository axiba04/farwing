// Generated from Android fields; expected bytes use an independent Node encoder.
import XCTest
import Foundation
@testable import FarwingProtocol

final class AllFppMessagesTests: XCTestCase {
    private func golden<M: ProtoMessage>(_ message: M, _ hex: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let expected = try FarwingCrypto.unhex(hex)
        XCTAssertEqual(message.encode(), expected, file: file, line: line)
        XCTAssertEqual(try M.decode(expected), message, file: file, line: line)
        XCTAssertEqual(try M.decode(expected + Data([0xf8,0xff,0x7f,0x49])), message, file: file, line: line)
    }
    func testAnnotationMessage() throws {
        try golden(Fpp.AnnotationMessage(`op`: Fpp.AnnotationOp.show(true)), "0801")
        XCTAssertEqual(try Fpp.AnnotationMessage.decode(Data()), Fpp.AnnotationMessage())
    }
    func testStroke() throws {
        try golden(Fpp.Stroke(`id`: 4000000001, `screen`: -123, `points`: [Fpp.AnnotationPoint(`x`: 0.25, `y`: 0.25)], `width`: 0.25, `color`: 4000000001), "0881d0acf30e1085ffffffffffffffff011a0a0d0000803e150000803e250000803e2d01286bee")
        XCTAssertEqual(try Fpp.Stroke.decode(Data()), Fpp.Stroke())
    }
    func testAnnotationPoint() throws {
        try golden(Fpp.AnnotationPoint(`x`: 0.25, `y`: 0.25), "0d0000803e150000803e")
        XCTAssertEqual(try Fpp.AnnotationPoint.decode(Data()), Fpp.AnnotationPoint())
    }
    func testStrokeId() throws {
        try golden(Fpp.StrokeId(`id`: 4000000001, `screen`: -123), "0881d0acf30e1085ffffffffffffffff01")
        XCTAssertEqual(try Fpp.StrokeId.decode(Data()), Fpp.StrokeId())
    }
    func testBoard() throws {
        try golden(Fpp.Board(`screen`: -123, `color`: 4000000001), "0885ffffffffffffffff011501286bee")
        XCTAssertEqual(try Fpp.Board.decode(Data()), Fpp.Board())
    }
    func testStrokes() throws {
        try golden(Fpp.Strokes(`strokes`: [Fpp.Stroke(`id`: 4000000001, `screen`: -123, `points`: [Fpp.AnnotationPoint(`x`: 0.25, `y`: 0.25)], `width`: 0.25, `color`: 4000000001)]), "0a270881d0acf30e1085ffffffffffffffff011a0a0d0000803e150000803e250000803e2d01286bee")
        XCTAssertEqual(try Fpp.Strokes.decode(Data()), Fpp.Strokes())
    }
    func testReset() throws {
        try golden(Fpp.Reset(), "")
        XCTAssertEqual(try Fpp.Reset.decode(Data()), Fpp.Reset())
    }
    func testAudioMessage() throws {
        try golden(Fpp.AudioMessage(`body`: Fpp.AudioBody.state(Fpp.AudioState(`revision`: 18446744073709551614, `kbps`: 4000000001, `effectiveBps`: 4000000001))), "0a1708feffffffffffffffff011081d0acf30e1881d0acf30e")
        XCTAssertEqual(try Fpp.AudioMessage.decode(Data()), Fpp.AudioMessage())
    }
    func testAudioState() throws {
        try golden(Fpp.AudioState(`revision`: 18446744073709551614, `kbps`: 4000000001, `effectiveBps`: 4000000001), "08feffffffffffffffff011081d0acf30e1881d0acf30e")
        XCTAssertEqual(try Fpp.AudioState.decode(Data()), Fpp.AudioState())
    }
    func testAudioRequest() throws {
        try golden(Fpp.AudioRequest(`kbps`: 4000000001), "0881d0acf30e")
        XCTAssertEqual(try Fpp.AudioRequest.decode(Data()), Fpp.AudioRequest())
    }
    func testCameras() throws {
        try golden(Fpp.Cameras(`cameras`: [Fpp.CameraInfo(`id`: -123, `name`: "设备🙂", `unavailable`: "设备🙂", `modes`: [Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123)], `owner`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `custom`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `running`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `chosenBy`: "设备🙂", `controls`: [Fpp.CameraControl(`control`: -123, `minimum`: -123, `maximum`: -123, `step`: -123, `default`: -123, `value`: -123, `canAuto`: true, `auto`: true)])]), "0ab7020885ffffffffffffffff01120ae8aebee5a487f09f99821a0ae8aebee5a487f09f998222230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff012a3f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e323f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e3a3f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e420ae8aebee5a487f09f99824a1e0885ffffffffffffffff0110f50118f50120f50128f50130f50138014001")
        XCTAssertEqual(try Fpp.Cameras.decode(Data()), Fpp.Cameras())
    }
    func testCameraInfo() throws {
        try golden(Fpp.CameraInfo(`id`: -123, `name`: "设备🙂", `unavailable`: "设备🙂", `modes`: [Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123)], `owner`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `custom`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `running`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `chosenBy`: "设备🙂", `controls`: [Fpp.CameraControl(`control`: -123, `minimum`: -123, `maximum`: -123, `step`: -123, `default`: -123, `value`: -123, `canAuto`: true, `auto`: true)]), "0885ffffffffffffffff01120ae8aebee5a487f09f99821a0ae8aebee5a487f09f998222230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff012a3f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e323f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e3a3f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e420ae8aebee5a487f09f99824a1e0885ffffffffffffffff0110f50118f50120f50128f50130f50138014001")
        XCTAssertEqual(try Fpp.CameraInfo.decode(Data()), Fpp.CameraInfo())
    }
    func testCameraMode() throws {
        try golden(Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), "0881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff01")
        XCTAssertEqual(try Fpp.CameraMode.decode(Data()), Fpp.CameraMode())
    }
    func testCameraParams() throws {
        try golden(Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), "0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e")
        XCTAssertEqual(try Fpp.CameraParams.decode(Data()), Fpp.CameraParams())
    }
    func testCameraControl() throws {
        try golden(Fpp.CameraControl(`control`: -123, `minimum`: -123, `maximum`: -123, `step`: -123, `default`: -123, `value`: -123, `canAuto`: true, `auto`: true), "0885ffffffffffffffff0110f50118f50120f50128f50130f50138014001")
        XCTAssertEqual(try Fpp.CameraControl.decode(Data()), Fpp.CameraControl())
    }
    func testListenControl() throws {
        try golden(Fpp.ListenControl(`start`: true), "0801")
        XCTAssertEqual(try Fpp.ListenControl.decode(Data()), Fpp.ListenControl())
    }
    func testCameraRequest() throws {
        try golden(Fpp.CameraRequest(`op`: Fpp.CameraOp.params(Fpp.SetCameraParams(`camera`: -123, `params`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001)))), "0a4c0885ffffffffffffffff01123f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e")
        XCTAssertEqual(try Fpp.CameraRequest.decode(Data()), Fpp.CameraRequest())
    }
    func testSetCameraParams() throws {
        try golden(Fpp.SetCameraParams(`camera`: -123, `params`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001)), "0885ffffffffffffffff01123f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e")
        XCTAssertEqual(try Fpp.SetCameraParams.decode(Data()), Fpp.SetCameraParams())
    }
    func testCameraAdjust() throws {
        try golden(Fpp.CameraAdjust(`camera`: -123, `control`: -123, `value`: -123, `auto`: true), "0885ffffffffffffffff011085ffffffffffffffff0118f5012001")
        XCTAssertEqual(try Fpp.CameraAdjust.decode(Data()), Fpp.CameraAdjust())
    }
    func testClipboardFormat() throws {
        try golden(Fpp.ClipboardFormat(`id`: 4000000001, `name`: "设备🙂"), "0881d0acf30e120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.ClipboardFormat.decode(Data()), Fpp.ClipboardFormat())
    }
    func testClipboardFileItem() throws {
        try golden(Fpp.ClipboardFileItem(`path`: "设备🙂", `attributes`: 4000000001, `mtime`: 18446744073709551614, `size`: 18446744073709551614), "0a0ae8aebee5a487f09f99821081d0acf30e18feffffffffffffffff0120feffffffffffffffff01")
        XCTAssertEqual(try Fpp.ClipboardFileItem.decode(Data()), Fpp.ClipboardFileItem())
    }
    func testOffer() throws {
        try golden(Fpp.Offer(`offer`: 4000000001, `formats`: [Fpp.ClipboardFormat(`id`: 4000000001, `name`: "设备🙂")]), "0881d0acf30e12120881d0acf30e120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Offer.decode(Data()), Fpp.Offer())
    }
    func testFetch() throws {
        try golden(Fpp.Fetch(`offer`: 4000000001, `format`: Fpp.ClipboardFormat(`id`: 4000000001, `name`: "设备🙂"), `stream`: 4000000001), "0881d0acf30e12120881d0acf30e120ae8aebee5a487f09f99821881d0acf30e")
        XCTAssertEqual(try Fpp.Fetch.decode(Data()), Fpp.Fetch())
    }
    func testData() throws {
        try golden(Fpp.Data(`size`: 18446744073709551614, `inline`: Data([0,255,1])), "08feffffffffffffffff01120300ff01")
        XCTAssertEqual(try Fpp.Data.decode(Data()), Fpp.Data())
    }
    func testListFiles() throws {
        try golden(Fpp.ListFiles(`offer`: 4000000001), "0881d0acf30e")
        XCTAssertEqual(try Fpp.ListFiles.decode(Data()), Fpp.ListFiles())
    }
    func testFiles() throws {
        try golden(Fpp.Files(`items`: [Fpp.ClipboardFileItem(`path`: "设备🙂", `attributes`: 4000000001, `mtime`: 18446744073709551614, `size`: 18446744073709551614)]), "0a280a0ae8aebee5a487f09f99821081d0acf30e18feffffffffffffffff0120feffffffffffffffff01")
        XCTAssertEqual(try Fpp.Files.decode(Data()), Fpp.Files())
    }
    func testReadFile() throws {
        try golden(Fpp.ReadFile(`offer`: 4000000001, `index`: 4000000001, `offset`: 18446744073709551614, `length`: 4000000001, `stream`: 4000000001), "0881d0acf30e1081d0acf30e18feffffffffffffffff012081d0acf30e2881d0acf30e")
        XCTAssertEqual(try Fpp.ReadFile.decode(Data()), Fpp.ReadFile())
    }
    func testRelease() throws {
        try golden(Fpp.Release(`offer`: 4000000001), "0881d0acf30e")
        XCTAssertEqual(try Fpp.Release.decode(Data()), Fpp.Release())
    }
    func testAbort() throws {
        try golden(Fpp.Abort(`stream`: 4000000001), "0881d0acf30e")
        XCTAssertEqual(try Fpp.Abort.decode(Data()), Fpp.Abort())
    }
    func testClipboardMessage() throws {
        try golden(Fpp.ClipboardMessage(`body`: Fpp.ClipboardBody.offer(Fpp.Offer(`offer`: 4000000001, `formats`: [Fpp.ClipboardFormat(`id`: 4000000001, `name`: "设备🙂")]))), "0a1a0881d0acf30e12120881d0acf30e120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.ClipboardMessage.decode(Data()), Fpp.ClipboardMessage())
    }
    func testPull() throws {
        try golden(Fpp.Pull(), "")
        XCTAssertEqual(try Fpp.Pull.decode(Data()), Fpp.Pull())
    }
    func testCursorMessage() throws {
        try golden(Fpp.CursorMessage(`shape`: Fpp.CursorShape(`posX`: -123, `posY`: -123, `width`: -123, `height`: -123, `byteValue`: Data([0,255,1]), `cursorType`: -123, `coordinateXScale`: -0.125, `coordinateYScale`: -0.125, `screenId`: -123), `participants`: [Fpp.ParticipantPointer(`id`: 18446744073709551614, `screenId`: -123, `x`: 0.25, `y`: 0.25, `visible`: true, `idleMs`: 4000000001, `click`: Fpp.Click(`button`: -123, `phase`: -123), `clickSeq`: 4000000001)], `pointers`: true), "0a590885ffffffffffffffff011085ffffffffffffffff011885ffffffffffffffff012085ffffffffffffffff012a0300ff013085ffffffffffffffff0139000000000000c0bf41000000000000c0bf4885ffffffffffffffff01124608feffffffffffffffff011085ffffffffffffffff011d0000803e250000803e28013081d0acf30e3a160885ffffffffffffffff011085ffffffffffffffff014081d0acf30e1801")
        XCTAssertEqual(try Fpp.CursorMessage.decode(Data()), Fpp.CursorMessage())
    }
    func testCursorShape() throws {
        try golden(Fpp.CursorShape(`posX`: -123, `posY`: -123, `width`: -123, `height`: -123, `byteValue`: Data([0,255,1]), `cursorType`: -123, `coordinateXScale`: -0.125, `coordinateYScale`: -0.125, `screenId`: -123), "0885ffffffffffffffff011085ffffffffffffffff011885ffffffffffffffff012085ffffffffffffffff012a0300ff013085ffffffffffffffff0139000000000000c0bf41000000000000c0bf4885ffffffffffffffff01")
        XCTAssertEqual(try Fpp.CursorShape.decode(Data()), Fpp.CursorShape())
    }
    func testDragMessage() throws {
        try golden(Fpp.DragMessage(`token`: 18446744073709551614, `drag`: 18446744073709551614, `sequence`: 18446744073709551614, `payload`: Fpp.DragPayload.hello(4000000001)), "08feffffffffffffffff0110feffffffffffffffff0118feffffffffffffffff012081d0acf30e")
        XCTAssertEqual(try Fpp.DragMessage.decode(Data()), Fpp.DragMessage())
    }
    func testDragImage() throws {
        try golden(Fpp.DragImage(`width`: 4000000001, `height`: 4000000001, `pixels`: Data([0,255,1])), "0881d0acf30e1081d0acf30e1a0300ff01")
        XCTAssertEqual(try Fpp.DragImage.decode(Data()), Fpp.DragImage())
    }
    func testDragPoint() throws {
        try golden(Fpp.DragPoint(`screen`: -123, `x`: -0.125, `y`: -0.125), "0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf")
        XCTAssertEqual(try Fpp.DragPoint.decode(Data()), Fpp.DragPoint())
    }
    func testBegin() throws {
        try golden(Fpp.Begin(`point`: Fpp.DragPoint(`screen`: -123, `x`: -0.125, `y`: -0.125), `reverse`: true, `preserve`: true), "0a1d0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf10011801")
        XCTAssertEqual(try Fpp.Begin.decode(Data()), Fpp.Begin())
    }
    func testFeedback() throws {
        try golden(Fpp.Feedback(`ready`: true, `effect`: 4000000001), "08011081d0acf30e")
        XCTAssertEqual(try Fpp.Feedback.decode(Data()), Fpp.Feedback())
    }
    func testFinished() throws {
        try golden(Fpp.Finished(`stage`: 4000000001, `reason`: "设备🙂", `bytesRead`: 18446744073709551614), "0881d0acf30e120ae8aebee5a487f09f998218feffffffffffffffff01")
        XCTAssertEqual(try Fpp.Finished.decode(Data()), Fpp.Finished())
    }
    func testFileMessage() throws {
        try golden(Fpp.FileMessage(`body`: Fpp.FileBody.list(Fpp.ListDirectory(`path`: "设备🙂"))), "0a0c0a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.FileMessage.decode(Data()), Fpp.FileMessage())
    }
    func testListDirectory() throws {
        try golden(Fpp.ListDirectory(`path`: "设备🙂"), "0a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.ListDirectory.decode(Data()), Fpp.ListDirectory())
    }
    func testFileEntry() throws {
        try golden(Fpp.FileEntry(`name`: "设备🙂", `kind`: -123, `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `hidden`: true, `path`: "设备🙂", `icon`: "设备🙂"), "0a0ae8aebee5a487f09f99821085ffffffffffffffff0118feffffffffffffffff0120feffffffffffffffff012801320ae8aebee5a487f09f99823a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.FileEntry.decode(Data()), Fpp.FileEntry())
    }
    func testListing() throws {
        try golden(Fpp.Listing(`path`: "设备🙂", `entries`: [Fpp.FileEntry(`name`: "设备🙂", `kind`: -123, `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `hidden`: true, `path`: "设备🙂", `icon`: "设备🙂")]), "0a0ae8aebee5a487f09f998212470a0ae8aebee5a487f09f99821085ffffffffffffffff0118feffffffffffffffff0120feffffffffffffffff012801320ae8aebee5a487f09f99823a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Listing.decode(Data()), Fpp.Listing())
    }
    func testMakeDir() throws {
        try golden(Fpp.MakeDir(`parent`: "设备🙂", `name`: "设备🙂"), "0a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.MakeDir.decode(Data()), Fpp.MakeDir())
    }
    func testRename() throws {
        try golden(Fpp.Rename(`path`: "设备🙂", `name`: "设备🙂"), "0a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Rename.decode(Data()), Fpp.Rename())
    }
    func testRemove() throws {
        try golden(Fpp.Remove(`path`: "设备🙂", `recursive`: true), "0a0ae8aebee5a487f09f99821001")
        XCTAssertEqual(try Fpp.Remove.decode(Data()), Fpp.Remove())
    }
    func testDone() throws {
        try golden(Fpp.Done(`path`: "设备🙂"), "0a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Done.decode(Data()), Fpp.Done())
    }
    func testExists() throws {
        try golden(Fpp.Exists(`dir`: "设备🙂", `names`: ["设备🙂"]), "0a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Exists.decode(Data()), Fpp.Exists())
    }
    func testExisting() throws {
        try golden(Fpp.Existing(`present`: ["设备🙂"], `writing`: ["设备🙂"]), "0a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Existing.decode(Data()), Fpp.Existing())
    }
    func testFileItem() throws {
        try golden(Fpp.FileItem(`path`: "设备🙂", `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `dir`: true), "0a0ae8aebee5a487f09f998210feffffffffffffffff0118feffffffffffffffff012001")
        XCTAssertEqual(try Fpp.FileItem.decode(Data()), Fpp.FileItem())
    }
    func testUpload() throws {
        try golden(Fpp.Upload(`transfer`: 4000000001, `dir`: "设备🙂", `folder`: "设备🙂", `items`: [Fpp.FileItem(`path`: "设备🙂", `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `dir`: true)], `conflict`: -123, `key`: "设备🙂"), "0881d0acf30e120ae8aebee5a487f09f99821a0ae8aebee5a487f09f998222240a0ae8aebee5a487f09f998210feffffffffffffffff0118feffffffffffffffff0120012885ffffffffffffffff01320ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Upload.decode(Data()), Fpp.Upload())
    }
    func testItemPlan() throws {
        try golden(Fpp.ItemPlan(`offset`: 18446744073709551614, `tailSha256`: Data([0,255,1]), `skip`: true), "08feffffffffffffffff01120300ff011801")
        XCTAssertEqual(try Fpp.ItemPlan.decode(Data()), Fpp.ItemPlan())
    }
    func testPlan() throws {
        try golden(Fpp.Plan(`transfer`: 4000000001, `items`: [Fpp.ItemPlan(`offset`: 18446744073709551614, `tailSha256`: Data([0,255,1]), `skip`: true)]), "0881d0acf30e121208feffffffffffffffff01120300ff011801")
        XCTAssertEqual(try Fpp.Plan.decode(Data()), Fpp.Plan())
    }
    func testUploadStart() throws {
        try golden(Fpp.UploadStart(`transfer`: 4000000001, `offsets`: [18446744073709551614]), "0881d0acf30e120afeffffffffffffffff01")
        XCTAssertEqual(try Fpp.UploadStart.decode(Data()), Fpp.UploadStart())
    }
    func testDownload() throws {
        try golden(Fpp.Download(`transfer`: 4000000001, `paths`: ["设备🙂"], `key`: "设备🙂"), "0881d0acf30e120ae8aebee5a487f09f99821a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Download.decode(Data()), Fpp.Download())
    }
    func testManifest() throws {
        try golden(Fpp.Manifest(`transfer`: 4000000001, `folder`: "设备🙂", `items`: [Fpp.FileItem(`path`: "设备🙂", `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `dir`: true)]), "0881d0acf30e120ae8aebee5a487f09f99821a240a0ae8aebee5a487f09f998210feffffffffffffffff0118feffffffffffffffff012001")
        XCTAssertEqual(try Fpp.Manifest.decode(Data()), Fpp.Manifest())
    }
    func testDownloadStart() throws {
        try golden(Fpp.DownloadStart(`transfer`: 4000000001, `items`: [Fpp.ItemPlan(`offset`: 18446744073709551614, `tailSha256`: Data([0,255,1]), `skip`: true)]), "0881d0acf30e121208feffffffffffffffff01120300ff011801")
        XCTAssertEqual(try Fpp.DownloadStart.decode(Data()), Fpp.DownloadStart())
    }
    func testAccepted() throws {
        try golden(Fpp.Accepted(`offsets`: [18446744073709551614]), "0a0afeffffffffffffffff01")
        XCTAssertEqual(try Fpp.Accepted.decode(Data()), Fpp.Accepted())
    }
    func testFileCancel() throws {
        try golden(Fpp.FileCancel(`transfer`: 4000000001, `key`: "设备🙂", `discard`: true), "0881d0acf30e120ae8aebee5a487f09f99821801")
        XCTAssertEqual(try Fpp.FileCancel.decode(Data()), Fpp.FileCancel())
    }
    func testItemDone() throws {
        try golden(Fpp.ItemDone(`transfer`: 4000000001, `entry`: 4000000001, `error`: "设备🙂"), "0881d0acf30e1081d0acf30e1a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.ItemDone.decode(Data()), Fpp.ItemDone())
    }
    func testPeerProfile() throws {
        try golden(Fpp.PeerProfile(`color`: 4000000001), "1081d0acf30e")
        XCTAssertEqual(try Fpp.PeerProfile.decode(Data()), Fpp.PeerProfile())
    }
    func testHello() throws {
        try golden(Fpp.Hello(`protocolVersion`: 4000000001, `minProtocolVersion`: 4000000001, `clientVersion`: "设备🙂", `features`: ["z":2,"a":1], `profile`: Fpp.PeerProfile(`color`: 4000000001)), "0881d0acf30e1081d0acf30e220ae8aebee5a487f09f99822a050a016110012a050a017a100242061081d0acf30e")
        XCTAssertEqual(try Fpp.Hello.decode(Data()), Fpp.Hello())
    }
    func testPeerError() throws {
        try golden(Fpp.PeerError(`code`: "设备🙂", `reason`: "设备🙂"), "0a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.PeerError.decode(Data()), Fpp.PeerError())
    }
    func testHostEvent() throws {
        try golden(Fpp.HostEvent(`kind`: -123, `actor`: "设备🙂"), "0885ffffffffffffffff011a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.HostEvent.decode(Data()), Fpp.HostEvent())
    }
    func testPermissions() throws {
        try golden(Fpp.Permissions(`grants`: ["设备🙂"]), "0a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Permissions.decode(Data()), Fpp.Permissions())
    }
    func testInputMessage() throws {
        try golden(Fpp.InputMessage(`kind`: Fpp.InputKind.key(Fpp.Key(`usage`: 4000000001, `down`: true, `repeat`: true))), "0a0a0881d0acf30e10011801")
        XCTAssertEqual(try Fpp.InputMessage.decode(Data()), Fpp.InputMessage())
    }
    func testText() throws {
        try golden(Fpp.Text(`value`: "设备🙂"), "0a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Text.decode(Data()), Fpp.Text())
    }
    func testTextControl() throws {
        try golden(Fpp.TextControl(`kind`: -123, `count`: 4000000001), "0885ffffffffffffffff011081d0acf30e")
        XCTAssertEqual(try Fpp.TextControl.decode(Data()), Fpp.TextControl())
    }
    func testKey() throws {
        try golden(Fpp.Key(`usage`: 4000000001, `down`: true, `repeat`: true), "0881d0acf30e10011801")
        XCTAssertEqual(try Fpp.Key.decode(Data()), Fpp.Key())
    }
    func testLockState() throws {
        try golden(Fpp.LockState(`caps`: true, `num`: true, `scroll`: true, `seq`: 4000000001), "0801100118012081d0acf30e")
        XCTAssertEqual(try Fpp.LockState.decode(Data()), Fpp.LockState())
    }
    func testMouseAbsolute() throws {
        try golden(Fpp.MouseAbsolute(`screenId`: -123, `x`: -0.125, `y`: -0.125), "0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf")
        XCTAssertEqual(try Fpp.MouseAbsolute.decode(Data()), Fpp.MouseAbsolute())
    }
    func testMouseRelative() throws {
        try golden(Fpp.MouseRelative(`dx`: -123, `dy`: -123), "08f50110f501")
        XCTAssertEqual(try Fpp.MouseRelative.decode(Data()), Fpp.MouseRelative())
    }
    func testMouseButton() throws {
        try golden(Fpp.MouseButton(`button`: 4000000001, `down`: true), "0881d0acf30e1001")
        XCTAssertEqual(try Fpp.MouseButton.decode(Data()), Fpp.MouseButton())
    }
    func testMouseWheel() throws {
        try golden(Fpp.MouseWheel(`dx`: -123, `dy`: -123), "08f50110f501")
        XCTAssertEqual(try Fpp.MouseWheel.decode(Data()), Fpp.MouseWheel())
    }
    func testHeartbeat() throws {
        try golden(Fpp.Heartbeat(), "")
        XCTAssertEqual(try Fpp.Heartbeat.decode(Data()), Fpp.Heartbeat())
    }
    func testPolicyRequest() throws {
        try golden(Fpp.PolicyRequest(`enabled`: true), "0801")
        XCTAssertEqual(try Fpp.PolicyRequest.decode(Data()), Fpp.PolicyRequest())
    }
    func testPointer() throws {
        try golden(Fpp.Pointer(`seq`: 4000000001, `screenId`: -123, `x`: 0.25, `y`: 0.25, `visible`: true, `click`: Fpp.Click(`button`: -123, `phase`: -123)), "0881d0acf30e1085ffffffffffffffff011d0000803e250000803e280132160885ffffffffffffffff011085ffffffffffffffff01")
        XCTAssertEqual(try Fpp.Pointer.decode(Data()), Fpp.Pointer())
    }
    func testClick() throws {
        try golden(Fpp.Click(`button`: -123, `phase`: -123), "0885ffffffffffffffff011085ffffffffffffffff01")
        XCTAssertEqual(try Fpp.Click.decode(Data()), Fpp.Click())
    }
    func testParticipant() throws {
        try golden(Fpp.Participant(`id`: 18446744073709551614, `nickname`: "设备🙂", `deviceName`: "设备🙂", `relation`: "设备🙂", `color`: 4000000001, `control`: true, `you`: true, `joinedMs`: -9007199254740993, `listening`: true), "08feffffffffffffffff01120ae8aebee5a487f09f99821a0ae8aebee5a487f09f9982220ae8aebee5a487f09f99822d01286bee3001380140ffffffffffffffefff014801")
        XCTAssertEqual(try Fpp.Participant.decode(Data()), Fpp.Participant())
    }
    func testParticipants() throws {
        try golden(Fpp.Participants(`participants`: [Fpp.Participant(`id`: 18446744073709551614, `nickname`: "设备🙂", `deviceName`: "设备🙂", `relation`: "设备🙂", `color`: 4000000001, `control`: true, `you`: true, `joinedMs`: -9007199254740993, `listening`: true)], `controlling`: 18446744073709551614), "0a4508feffffffffffffffff01120ae8aebee5a487f09f99821a0ae8aebee5a487f09f9982220ae8aebee5a487f09f99822d01286bee3001380140ffffffffffffffefff01480110feffffffffffffffff01")
        XCTAssertEqual(try Fpp.Participants.decode(Data()), Fpp.Participants())
    }
    func testParticipantPointer() throws {
        try golden(Fpp.ParticipantPointer(`id`: 18446744073709551614, `screenId`: -123, `x`: 0.25, `y`: 0.25, `visible`: true, `idleMs`: 4000000001, `click`: Fpp.Click(`button`: -123, `phase`: -123), `clickSeq`: 4000000001), "08feffffffffffffffff011085ffffffffffffffff011d0000803e250000803e28013081d0acf30e3a160885ffffffffffffffff011085ffffffffffffffff014081d0acf30e")
        XCTAssertEqual(try Fpp.ParticipantPointer.decode(Data()), Fpp.ParticipantPointer())
    }
    func testSessionMessage() throws {
        try golden(Fpp.SessionMessage(`body`: Fpp.SessionBody.displays(Fpp.Displays(`revision`: 18446744073709551614, `displays`: [Fpp.Display(`id`: -123, `kind`: -123, `name`: "设备🙂", `primary`: true, `width`: 4000000001, `height`: 4000000001, `refreshHz`: 4000000001, `hdr`: true, `modes`: [Fpp.Size(`width`: 4000000001, `height`: 4000000001)], `preferred`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `initial`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `scale`: 4000000001, `recommendedScale`: 4000000001, `scales`: [4000000001], `track`: -123, `mirror`: true, `quarterTurns`: 4000000001)], `active`: -123))), "0aa30108feffffffffffffffff01128a010885ffffffffffffffff011085ffffffffffffffff011a0ae8aebee5a487f09f998220012881d0acf30e3081d0acf30e3881d0acf30e40014a0c0881d0acf30e1081d0acf30e520c0881d0acf30e1081d0acf30e5a0c0881d0acf30e1081d0acf30e6081d0acf30e6881d0acf30e720581d0acf30e7885ffffffffffffffff01800101880181d0acf30e1885ffffffffffffffff01")
        XCTAssertEqual(try Fpp.SessionMessage.decode(Data()), Fpp.SessionMessage())
    }
    func testVideoFeedback() throws {
        try golden(Fpp.VideoFeedback(`ssrc`: 4000000001, `epoch`: 4000000001, `decoded`: 4000000001, `ltr`: [4000000001], `recover`: true, `request`: 4000000001, `rtpTimestamp`: 4000000001), "0d01286bee1081d0acf30e1881d0acf30e220581d0acf30e28013081d0acf30e3d01286bee")
        XCTAssertEqual(try Fpp.VideoFeedback.decode(Data()), Fpp.VideoFeedback())
    }
    func testForward() throws {
        try golden(Fpp.Forward(`generation`: 4000000001, `room`: "设备🙂", `mode`: "设备🙂", `tracks`: [Fpp.ForwardedTrack(`index`: 4000000001, `track`: "设备🙂")], `session`: "设备🙂", `key`: Data([0,255,1]), `keyId`: 4000000001, `audio`: "设备🙂"), "0881d0acf30e120ae8aebee5a487f09f99821a0ae8aebee5a487f09f998222120881d0acf30e120ae8aebee5a487f09f99822a0ae8aebee5a487f09f9982320300ff013881d0acf30e420ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.Forward.decode(Data()), Fpp.Forward())
    }
    func testForwardedTrack() throws {
        try golden(Fpp.ForwardedTrack(`index`: 4000000001, `track`: "设备🙂"), "0881d0acf30e120ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.ForwardedTrack.decode(Data()), Fpp.ForwardedTrack())
    }
    func testForwardStatus() throws {
        try golden(Fpp.ForwardStatus(`generation`: 4000000001, `receiving`: true, `error`: "设备🙂"), "0881d0acf30e10011a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.ForwardStatus.decode(Data()), Fpp.ForwardStatus())
    }
    func testCaptureControl() throws {
        try golden(Fpp.CaptureControl(`screenId`: -123, `start`: true, `track`: -123), "0885ffffffffffffffff0110011885ffffffffffffffff01")
        XCTAssertEqual(try Fpp.CaptureControl.decode(Data()), Fpp.CaptureControl())
    }
    func testMicrophoneState() throws {
        try golden(Fpp.MicrophoneState(`state`: -123), "0885ffffffffffffffff01")
        XCTAssertEqual(try Fpp.MicrophoneState.decode(Data()), Fpp.MicrophoneState())
    }
    func testClipboardPermission() throws {
        try golden(Fpp.ClipboardPermission(`enabled`: true), "0801")
        XCTAssertEqual(try Fpp.ClipboardPermission.decode(Data()), Fpp.ClipboardPermission())
    }
    func testStreamSettings() throws {
        try golden(Fpp.StreamSettings(`quality`: -123, `bitrateKbps`: 4000000001, `fps`: 4000000001, `chroma444`: true, `hdr`: true, `codec`: -123, `cursor`: true, `weakNetwork`: -123, `cinema`: true), "0885ffffffffffffffff011081d0acf30e1881d0acf30e200128013085ffffffffffffffff0138014085ffffffffffffffff014801")
        XCTAssertEqual(try Fpp.StreamSettings.decode(Data()), Fpp.StreamSettings())
    }
    func testStreamRequest() throws {
        try golden(Fpp.StreamRequest(`quality`: -123, `bitrateKbps`: 4000000001, `fps`: 4000000001, `chroma444`: true, `hdr`: true, `codec`: -123, `cursor`: true, `weakNetwork`: -123, `cinema`: true), "0885ffffffffffffffff011081d0acf30e1881d0acf30e200128013085ffffffffffffffff0138014085ffffffffffffffff014801")
        XCTAssertEqual(try Fpp.StreamRequest.decode(Data()), Fpp.StreamRequest())
    }
    func testStreamState() throws {
        try golden(Fpp.StreamState(`revision`: 18446744073709551614, `settings`: Fpp.StreamSettings(`quality`: -123, `bitrateKbps`: 4000000001, `fps`: 4000000001, `chroma444`: true, `hdr`: true, `codec`: -123, `cursor`: true, `weakNetwork`: -123, `cinema`: true), `limits`: Fpp.StreamLimits(`codecs`: [-123], `chroma444`: true, `hdr`: true, `maxQuality`: -123), `tracks`: [Fpp.TrackState(`track`: 4000000001, `screen`: -123, `codec`: -123, `chroma444`: true, `hdr`: true, `bit10`: true, `quality`: -123, `fps`: 4000000001, `hardware`: true, `encoder`: "设备🙂", `capture`: "设备🙂")]), "08feffffffffffffffff0112350885ffffffffffffffff011081d0acf30e1881d0acf30e200128013085ffffffffffffffff0138014085ffffffffffffffff0148011a1b0a0a85ffffffffffffffff01100118012085ffffffffffffffff01224d0881d0acf30e1085ffffffffffffffff011885ffffffffffffffff012001280130013885ffffffffffffffff015081d0acf30e5801620ae8aebee5a487f09f99826a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.StreamState.decode(Data()), Fpp.StreamState())
    }
    func testStreamLimits() throws {
        try golden(Fpp.StreamLimits(`codecs`: [-123], `chroma444`: true, `hdr`: true, `maxQuality`: -123), "0a0a85ffffffffffffffff01100118012085ffffffffffffffff01")
        XCTAssertEqual(try Fpp.StreamLimits.decode(Data()), Fpp.StreamLimits())
    }
    func testTrackState() throws {
        try golden(Fpp.TrackState(`track`: 4000000001, `screen`: -123, `codec`: -123, `chroma444`: true, `hdr`: true, `bit10`: true, `quality`: -123, `fps`: 4000000001, `hardware`: true, `encoder`: "设备🙂", `capture`: "设备🙂"), "0881d0acf30e1085ffffffffffffffff011885ffffffffffffffff012001280130013885ffffffffffffffff015081d0acf30e5801620ae8aebee5a487f09f99826a0ae8aebee5a487f09f9982")
        XCTAssertEqual(try Fpp.TrackState.decode(Data()), Fpp.TrackState())
    }
    func testReceiverStats() throws {
        try golden(Fpp.ReceiverStats(`receiveFps`: 0.25, `decodeFps`: 0.25, `renderFps`: 0.25, `decodeDelayMs`: 0.25, `droppedFrames`: 4000000001), "0d0000803e150000803e1d0000803e250000803e2881d0acf30e")
        XCTAssertEqual(try Fpp.ReceiverStats.decode(Data()), Fpp.ReceiverStats())
    }
    func testDisplays() throws {
        try golden(Fpp.Displays(`revision`: 18446744073709551614, `displays`: [Fpp.Display(`id`: -123, `kind`: -123, `name`: "设备🙂", `primary`: true, `width`: 4000000001, `height`: 4000000001, `refreshHz`: 4000000001, `hdr`: true, `modes`: [Fpp.Size(`width`: 4000000001, `height`: 4000000001)], `preferred`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `initial`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `scale`: 4000000001, `recommendedScale`: 4000000001, `scales`: [4000000001], `track`: -123, `mirror`: true, `quarterTurns`: 4000000001)], `active`: -123), "08feffffffffffffffff01128a010885ffffffffffffffff011085ffffffffffffffff011a0ae8aebee5a487f09f998220012881d0acf30e3081d0acf30e3881d0acf30e40014a0c0881d0acf30e1081d0acf30e520c0881d0acf30e1081d0acf30e5a0c0881d0acf30e1081d0acf30e6081d0acf30e6881d0acf30e720581d0acf30e7885ffffffffffffffff01800101880181d0acf30e1885ffffffffffffffff01")
        XCTAssertEqual(try Fpp.Displays.decode(Data()), Fpp.Displays())
    }
    func testDisplay() throws {
        try golden(Fpp.Display(`id`: -123, `kind`: -123, `name`: "设备🙂", `primary`: true, `width`: 4000000001, `height`: 4000000001, `refreshHz`: 4000000001, `hdr`: true, `modes`: [Fpp.Size(`width`: 4000000001, `height`: 4000000001)], `preferred`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `initial`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `scale`: 4000000001, `recommendedScale`: 4000000001, `scales`: [4000000001], `track`: -123, `mirror`: true, `quarterTurns`: 4000000001), "0885ffffffffffffffff011085ffffffffffffffff011a0ae8aebee5a487f09f998220012881d0acf30e3081d0acf30e3881d0acf30e40014a0c0881d0acf30e1081d0acf30e520c0881d0acf30e1081d0acf30e5a0c0881d0acf30e1081d0acf30e6081d0acf30e6881d0acf30e720581d0acf30e7885ffffffffffffffff01800101880181d0acf30e")
        XCTAssertEqual(try Fpp.Display.decode(Data()), Fpp.Display())
    }
    func testSize() throws {
        try golden(Fpp.Size(`width`: 4000000001, `height`: 4000000001), "0881d0acf30e1081d0acf30e")
        XCTAssertEqual(try Fpp.Size.decode(Data()), Fpp.Size())
    }
    func testDisplayRequest() throws {
        try golden(Fpp.DisplayRequest(`op`: Fpp.DisplayOp.setMode(Fpp.SetMode(`id`: -123, `width`: 4000000001, `height`: 4000000001))), "0a170885ffffffffffffffff011081d0acf30e1881d0acf30e")
        XCTAssertEqual(try Fpp.DisplayRequest.decode(Data()), Fpp.DisplayRequest())
    }
    func testSetMode() throws {
        try golden(Fpp.SetMode(`id`: -123, `width`: 4000000001, `height`: 4000000001), "0885ffffffffffffffff011081d0acf30e1881d0acf30e")
        XCTAssertEqual(try Fpp.SetMode.decode(Data()), Fpp.SetMode())
    }
    func testSetScale() throws {
        try golden(Fpp.SetScale(`id`: -123, `scale`: 4000000001), "0885ffffffffffffffff011081d0acf30e")
        XCTAssertEqual(try Fpp.SetScale.decode(Data()), Fpp.SetScale())
    }
    func testAddVirtual() throws {
        try golden(Fpp.AddVirtual(`width`: 4000000001, `height`: 4000000001, `scale`: 4000000001), "0881d0acf30e1081d0acf30e1881d0acf30e")
        XCTAssertEqual(try Fpp.AddVirtual.decode(Data()), Fpp.AddVirtual())
    }
    func testRemoveDisplay() throws {
        try golden(Fpp.RemoveDisplay(`id`: -123), "0885ffffffffffffffff01")
        XCTAssertEqual(try Fpp.RemoveDisplay.decode(Data()), Fpp.RemoveDisplay())
    }
    func testExitExclusive() throws {
        try golden(Fpp.ExitExclusive(), "")
        XCTAssertEqual(try Fpp.ExitExclusive.decode(Data()), Fpp.ExitExclusive())
    }
    func testTouch() throws {
        try golden(Fpp.Touch(`screenId`: -123, `contacts`: [Fpp.Contact(`id`: 4000000001, `phase`: -123, `x`: 0.25, `y`: 0.25, `pressure`: 0.25, `width`: 0.25, `height`: 0.25, `orientation`: 4000000001)], `timeUs`: 4000000001), "0885ffffffffffffffff0112300881d0acf30e1085ffffffffffffffff011d0000803e250000803e2d0000803e350000803e3d0000803e4081d0acf30e1881d0acf30e")
        XCTAssertEqual(try Fpp.Touch.decode(Data()), Fpp.Touch())
    }
    func testContact() throws {
        try golden(Fpp.Contact(`id`: 4000000001, `phase`: -123, `x`: 0.25, `y`: 0.25, `pressure`: 0.25, `width`: 0.25, `height`: 0.25, `orientation`: 4000000001), "0881d0acf30e1085ffffffffffffffff011d0000803e250000803e2d0000803e350000803e3d0000803e4081d0acf30e")
        XCTAssertEqual(try Fpp.Contact.decode(Data()), Fpp.Contact())
    }
    func testPen() throws {
        try golden(Fpp.Pen(`screenId`: -123, `samples`: [Fpp.PenSample(`phase`: -123, `x`: 0.25, `y`: 0.25, `pressure`: 0.25, `tiltX`: -123, `tiltY`: -123, `twist`: 4000000001, `buttons`: 4000000001, `ageUs`: 4000000001)], `timeUs`: 4000000001), "0885ffffffffffffffff0112320885ffffffffffffffff01150000803e1d0000803e250000803e28f50130f5013881d0acf30e4081d0acf30e4881d0acf30e1881d0acf30e")
        XCTAssertEqual(try Fpp.Pen.decode(Data()), Fpp.Pen())
    }
    func testPenSample() throws {
        try golden(Fpp.PenSample(`phase`: -123, `x`: 0.25, `y`: 0.25, `pressure`: 0.25, `tiltX`: -123, `tiltY`: -123, `twist`: 4000000001, `buttons`: 4000000001, `ageUs`: 4000000001), "0885ffffffffffffffff01150000803e1d0000803e250000803e28f50130f5013881d0acf30e4081d0acf30e4881d0acf30e")
        XCTAssertEqual(try Fpp.PenSample.decode(Data()), Fpp.PenSample())
    }
    func testTransferChunk() throws {
        try golden(Fpp.TransferChunk(`stream`: 4000000001, `kind`: -123, `offset`: 18446744073709551614, `data`: Data([0,255,1]), `last`: true, `entry`: 4000000001), "0881d0acf30e1085ffffffffffffffff0118feffffffffffffffff01220300ff0128013081d0acf30e")
        XCTAssertEqual(try Fpp.TransferChunk.decode(Data()), Fpp.TransferChunk())
    }
    func testFlowControl() throws {
        try golden(Fpp.FlowControl(`channel`: -123, `stream`: 4000000001, `credit`: 18446744073709551614, `kind`: -123), "0885ffffffffffffffff011081d0acf30e18feffffffffffffffff012085ffffffffffffffff01")
        XCTAssertEqual(try Fpp.FlowControl.decode(Data()), Fpp.FlowControl())
    }
    func testTurnRequest() throws {
        try golden(Fpp.TurnRequest(`take`: true, `automatic`: true, `ask`: true), "080110011801")
        XCTAssertEqual(try Fpp.TurnRequest.decode(Data()), Fpp.TurnRequest())
    }
    func testAnnotationOpShow() throws { try golden(Fpp.AnnotationOp.show(true), "0801") }
    func testAnnotationOpDraw() throws { try golden(Fpp.AnnotationOp.draw(Fpp.Stroke(`id`: 4000000001, `screen`: -123, `points`: [Fpp.AnnotationPoint(`x`: 0.25, `y`: 0.25)], `width`: 0.25, `color`: 4000000001)), "12270881d0acf30e1085ffffffffffffffff011a0a0d0000803e150000803e250000803e2d01286bee") }
    func testAnnotationOpPut() throws { try golden(Fpp.AnnotationOp.put(Fpp.Stroke(`id`: 4000000001, `screen`: -123, `points`: [Fpp.AnnotationPoint(`x`: 0.25, `y`: 0.25)], `width`: 0.25, `color`: 4000000001)), "1a270881d0acf30e1085ffffffffffffffff011a0a0d0000803e150000803e250000803e2d01286bee") }
    func testAnnotationOpErase() throws { try golden(Fpp.AnnotationOp.erase(Fpp.StrokeId(`id`: 4000000001, `screen`: -123)), "22110881d0acf30e1085ffffffffffffffff01") }
    func testAnnotationOpClear() throws { try golden(Fpp.AnnotationOp.clear(true), "2801") }
    func testAnnotationOpBoard() throws { try golden(Fpp.AnnotationOp.board(Fpp.Board(`screen`: -123, `color`: 4000000001)), "32100885ffffffffffffffff011501286bee") }
    func testAnnotationOpRestore() throws { try golden(Fpp.AnnotationOp.restore(Fpp.Strokes(`strokes`: [Fpp.Stroke(`id`: 4000000001, `screen`: -123, `points`: [Fpp.AnnotationPoint(`x`: 0.25, `y`: 0.25)], `width`: 0.25, `color`: 4000000001)])), "3a290a270881d0acf30e1085ffffffffffffffff011a0a0d0000803e150000803e250000803e2d01286bee") }
    func testAnnotationOpReset() throws { try golden(Fpp.AnnotationOp.reset(Fpp.Reset()), "4200") }
    func testAudioBodyState() throws { try golden(Fpp.AudioBody.state(Fpp.AudioState(`revision`: 18446744073709551614, `kbps`: 4000000001, `effectiveBps`: 4000000001)), "0a1708feffffffffffffffff011081d0acf30e1881d0acf30e") }
    func testAudioBodyRequest() throws { try golden(Fpp.AudioBody.request(Fpp.AudioRequest(`kbps`: 4000000001)), "12060881d0acf30e") }
    func testCameraOpParams() throws { try golden(Fpp.CameraOp.params(Fpp.SetCameraParams(`camera`: -123, `params`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001))), "0a4c0885ffffffffffffffff01123f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e") }
    func testCameraOpReset() throws { try golden(Fpp.CameraOp.reset(-123), "1085ffffffffffffffff01") }
    func testCameraOpAdjust() throws { try golden(Fpp.CameraOp.adjust(Fpp.CameraAdjust(`camera`: -123, `control`: -123, `value`: -123, `auto`: true)), "1a1b0885ffffffffffffffff011085ffffffffffffffff0118f5012001") }
    func testClipboardBodyOffer() throws { try golden(Fpp.ClipboardBody.offer(Fpp.Offer(`offer`: 4000000001, `formats`: [Fpp.ClipboardFormat(`id`: 4000000001, `name`: "设备🙂")])), "0a1a0881d0acf30e12120881d0acf30e120ae8aebee5a487f09f9982") }
    func testClipboardBodyFetch() throws { try golden(Fpp.ClipboardBody.fetch(Fpp.Fetch(`offer`: 4000000001, `format`: Fpp.ClipboardFormat(`id`: 4000000001, `name`: "设备🙂"), `stream`: 4000000001)), "12200881d0acf30e12120881d0acf30e120ae8aebee5a487f09f99821881d0acf30e") }
    func testClipboardBodyData() throws { try golden(Fpp.ClipboardBody.data(Fpp.Data(`size`: 18446744073709551614, `inline`: Data([0,255,1]))), "1a1008feffffffffffffffff01120300ff01") }
    func testClipboardBodyListFiles() throws { try golden(Fpp.ClipboardBody.listFiles(Fpp.ListFiles(`offer`: 4000000001)), "22060881d0acf30e") }
    func testClipboardBodyFiles() throws { try golden(Fpp.ClipboardBody.files(Fpp.Files(`items`: [Fpp.ClipboardFileItem(`path`: "设备🙂", `attributes`: 4000000001, `mtime`: 18446744073709551614, `size`: 18446744073709551614)])), "2a2a0a280a0ae8aebee5a487f09f99821081d0acf30e18feffffffffffffffff0120feffffffffffffffff01") }
    func testClipboardBodyReadFile() throws { try golden(Fpp.ClipboardBody.readFile(Fpp.ReadFile(`offer`: 4000000001, `index`: 4000000001, `offset`: 18446744073709551614, `length`: 4000000001, `stream`: 4000000001)), "32230881d0acf30e1081d0acf30e18feffffffffffffffff012081d0acf30e2881d0acf30e") }
    func testClipboardBodyRelease() throws { try golden(Fpp.ClipboardBody.release(Fpp.Release(`offer`: 4000000001)), "3a060881d0acf30e") }
    func testClipboardBodyAbort() throws { try golden(Fpp.ClipboardBody.abort(Fpp.Abort(`stream`: 4000000001)), "42060881d0acf30e") }
    func testClipboardBodyPull() throws { try golden(Fpp.ClipboardBody.pull(Fpp.Pull()), "4a00") }
    func testDragPayloadHello() throws { try golden(Fpp.DragPayload.hello(4000000001), "2081d0acf30e") }
    func testDragPayloadHelloAck() throws { try golden(Fpp.DragPayload.helloAck(4000000001), "2881d0acf30e") }
    func testDragPayloadBegin() throws { try golden(Fpp.DragPayload.begin(Fpp.Begin(`point`: Fpp.DragPoint(`screen`: -123, `x`: -0.125, `y`: -0.125), `reverse`: true, `preserve`: true)), "32230a1d0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf10011801") }
    func testDragPayloadPosition() throws { try golden(Fpp.DragPayload.position(Fpp.DragPoint(`screen`: -123, `x`: -0.125, `y`: -0.125)), "3a1d0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf") }
    func testDragPayloadCommit() throws { try golden(Fpp.DragPayload.commit(Fpp.DragPoint(`screen`: -123, `x`: -0.125, `y`: -0.125)), "421d0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf") }
    func testDragPayloadCancel() throws { try golden(Fpp.DragPayload.cancel(true), "4801") }
    func testDragPayloadFeedback() throws { try golden(Fpp.DragPayload.feedback(Fpp.Feedback(`ready`: true, `effect`: 4000000001)), "5a0808011081d0acf30e") }
    func testDragPayloadFinished() throws { try golden(Fpp.DragPayload.finished(Fpp.Finished(`stage`: 4000000001, `reason`: "设备🙂", `bytesRead`: 18446744073709551614)), "621d0881d0acf30e120ae8aebee5a487f09f998218feffffffffffffffff01") }
    func testDragPayloadProbe() throws { try golden(Fpp.DragPayload.probe(Fpp.DragPoint(`screen`: -123, `x`: -0.125, `y`: -0.125)), "6a1d0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf") }
    func testDragPayloadProgress() throws { try golden(Fpp.DragPayload.progress(18446744073709551614), "70feffffffffffffffff01") }
    func testDragPayloadSourceReleased() throws { try golden(Fpp.DragPayload.sourceReleased(true), "7801") }
    func testDragPayloadAvailable() throws { try golden(Fpp.DragPayload.available(true), "800101") }
    func testDragPayloadImage() throws { try golden(Fpp.DragPayload.image(Fpp.DragImage(`width`: 4000000001, `height`: 4000000001, `pixels`: Data([0,255,1]))), "a201110881d0acf30e1081d0acf30e1a0300ff01") }
    func testDragPayloadResume() throws { try golden(Fpp.DragPayload.resume(Fpp.DragPoint(`screen`: -123, `x`: -0.125, `y`: -0.125)), "aa011d0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf") }
    func testDragPayloadResumed() throws { try golden(Fpp.DragPayload.resumed(true), "b00101") }
    func testDragPayloadHandoffDone() throws { try golden(Fpp.DragPayload.handoffDone(true), "b80101") }
    func testDragPayloadFiles() throws { try golden(Fpp.DragPayload.files(Data([0,255,1])), "c2010300ff01") }
    func testFileBodyList() throws { try golden(Fpp.FileBody.list(Fpp.ListDirectory(`path`: "设备🙂")), "0a0c0a0ae8aebee5a487f09f9982") }
    func testFileBodyMakeDir() throws { try golden(Fpp.FileBody.makeDir(Fpp.MakeDir(`parent`: "设备🙂", `name`: "设备🙂")), "12180a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982") }
    func testFileBodyRename() throws { try golden(Fpp.FileBody.rename(Fpp.Rename(`path`: "设备🙂", `name`: "设备🙂")), "1a180a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982") }
    func testFileBodyRemove() throws { try golden(Fpp.FileBody.remove(Fpp.Remove(`path`: "设备🙂", `recursive`: true)), "220e0a0ae8aebee5a487f09f99821001") }
    func testFileBodyExists() throws { try golden(Fpp.FileBody.exists(Fpp.Exists(`dir`: "设备🙂", `names`: ["设备🙂"])), "2a180a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982") }
    func testFileBodyUpload() throws { try golden(Fpp.FileBody.upload(Fpp.Upload(`transfer`: 4000000001, `dir`: "设备🙂", `folder`: "设备🙂", `items`: [Fpp.FileItem(`path`: "设备🙂", `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `dir`: true)], `conflict`: -123, `key`: "设备🙂")), "325b0881d0acf30e120ae8aebee5a487f09f99821a0ae8aebee5a487f09f998222240a0ae8aebee5a487f09f998210feffffffffffffffff0118feffffffffffffffff0120012885ffffffffffffffff01320ae8aebee5a487f09f9982") }
    func testFileBodyUploadStart() throws { try golden(Fpp.FileBody.uploadStart(Fpp.UploadStart(`transfer`: 4000000001, `offsets`: [18446744073709551614])), "3a120881d0acf30e120afeffffffffffffffff01") }
    func testFileBodyDownload() throws { try golden(Fpp.FileBody.download(Fpp.Download(`transfer`: 4000000001, `paths`: ["设备🙂"], `key`: "设备🙂")), "421e0881d0acf30e120ae8aebee5a487f09f99821a0ae8aebee5a487f09f9982") }
    func testFileBodyDownloadStart() throws { try golden(Fpp.FileBody.downloadStart(Fpp.DownloadStart(`transfer`: 4000000001, `items`: [Fpp.ItemPlan(`offset`: 18446744073709551614, `tailSha256`: Data([0,255,1]), `skip`: true)])), "4a1a0881d0acf30e121208feffffffffffffffff01120300ff011801") }
    func testFileBodyCancel() throws { try golden(Fpp.FileBody.cancel(Fpp.FileCancel(`transfer`: 4000000001, `key`: "设备🙂", `discard`: true)), "52140881d0acf30e120ae8aebee5a487f09f99821801") }
    func testFileBodyListing() throws { try golden(Fpp.FileBody.listing(Fpp.Listing(`path`: "设备🙂", `entries`: [Fpp.FileEntry(`name`: "设备🙂", `kind`: -123, `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `hidden`: true, `path`: "设备🙂", `icon`: "设备🙂")])), "a201550a0ae8aebee5a487f09f998212470a0ae8aebee5a487f09f99821085ffffffffffffffff0118feffffffffffffffff0120feffffffffffffffff012801320ae8aebee5a487f09f99823a0ae8aebee5a487f09f9982") }
    func testFileBodyDone() throws { try golden(Fpp.FileBody.done(Fpp.Done(`path`: "设备🙂")), "aa010c0a0ae8aebee5a487f09f9982") }
    func testFileBodyExisting() throws { try golden(Fpp.FileBody.existing(Fpp.Existing(`present`: ["设备🙂"], `writing`: ["设备🙂"])), "b201180a0ae8aebee5a487f09f9982120ae8aebee5a487f09f9982") }
    func testFileBodyPlan() throws { try golden(Fpp.FileBody.plan(Fpp.Plan(`transfer`: 4000000001, `items`: [Fpp.ItemPlan(`offset`: 18446744073709551614, `tailSha256`: Data([0,255,1]), `skip`: true)])), "ba011a0881d0acf30e121208feffffffffffffffff01120300ff011801") }
    func testFileBodyManifest() throws { try golden(Fpp.FileBody.manifest(Fpp.Manifest(`transfer`: 4000000001, `folder`: "设备🙂", `items`: [Fpp.FileItem(`path`: "设备🙂", `size`: 18446744073709551614, `mtimeNs`: 18446744073709551614, `dir`: true)])), "c201380881d0acf30e120ae8aebee5a487f09f99821a240a0ae8aebee5a487f09f998210feffffffffffffffff0118feffffffffffffffff012001") }
    func testFileBodyAccepted() throws { try golden(Fpp.FileBody.accepted(Fpp.Accepted(`offsets`: [18446744073709551614])), "ca010c0a0afeffffffffffffffff01") }
    func testFileBodyItemDone() throws { try golden(Fpp.FileBody.itemDone(Fpp.ItemDone(`transfer`: 4000000001, `entry`: 4000000001, `error`: "设备🙂")), "f201180881d0acf30e1081d0acf30e1a0ae8aebee5a487f09f9982") }
    func testInputKindKey() throws { try golden(Fpp.InputKind.key(Fpp.Key(`usage`: 4000000001, `down`: true, `repeat`: true)), "0a0a0881d0acf30e10011801") }
    func testInputKindLockState() throws { try golden(Fpp.InputKind.lockState(Fpp.LockState(`caps`: true, `num`: true, `scroll`: true, `seq`: 4000000001)), "120c0801100118012081d0acf30e") }
    func testInputKindMouseAbsolute() throws { try golden(Fpp.InputKind.mouseAbsolute(Fpp.MouseAbsolute(`screenId`: -123, `x`: -0.125, `y`: -0.125)), "1a1d0885ffffffffffffffff0111000000000000c0bf19000000000000c0bf") }
    func testInputKindMouseRelative() throws { try golden(Fpp.InputKind.mouseRelative(Fpp.MouseRelative(`dx`: -123, `dy`: -123)), "220608f50110f501") }
    func testInputKindMouseButton() throws { try golden(Fpp.InputKind.mouseButton(Fpp.MouseButton(`button`: 4000000001, `down`: true)), "2a080881d0acf30e1001") }
    func testInputKindMouseWheel() throws { try golden(Fpp.InputKind.mouseWheel(Fpp.MouseWheel(`dx`: -123, `dy`: -123)), "320608f50110f501") }
    func testInputKindSystemCommand() throws { try golden(Fpp.InputKind.systemCommand(-123), "3885ffffffffffffffff01") }
    func testInputKindHeartbeat() throws { try golden(Fpp.InputKind.heartbeat(Fpp.Heartbeat()), "4200") }
    func testInputKindText() throws { try golden(Fpp.InputKind.text(Fpp.Text(`value`: "设备🙂")), "4a0c0a0ae8aebee5a487f09f9982") }
    func testInputKindTextControl() throws { try golden(Fpp.InputKind.textControl(Fpp.TextControl(`kind`: -123, `count`: 4000000001)), "52110885ffffffffffffffff011081d0acf30e") }
    func testSessionBodyDisplays() throws { try golden(Fpp.SessionBody.displays(Fpp.Displays(`revision`: 18446744073709551614, `displays`: [Fpp.Display(`id`: -123, `kind`: -123, `name`: "设备🙂", `primary`: true, `width`: 4000000001, `height`: 4000000001, `refreshHz`: 4000000001, `hdr`: true, `modes`: [Fpp.Size(`width`: 4000000001, `height`: 4000000001)], `preferred`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `initial`: Fpp.Size(`width`: 4000000001, `height`: 4000000001), `scale`: 4000000001, `recommendedScale`: 4000000001, `scales`: [4000000001], `track`: -123, `mirror`: true, `quarterTurns`: 4000000001)], `active`: -123)), "0aa30108feffffffffffffffff01128a010885ffffffffffffffff011085ffffffffffffffff011a0ae8aebee5a487f09f998220012881d0acf30e3081d0acf30e3881d0acf30e40014a0c0881d0acf30e1081d0acf30e520c0881d0acf30e1081d0acf30e5a0c0881d0acf30e1081d0acf30e6081d0acf30e6881d0acf30e720581d0acf30e7885ffffffffffffffff01800101880181d0acf30e1885ffffffffffffffff01") }
    func testSessionBodyStream() throws { try golden(Fpp.SessionBody.stream(Fpp.StreamState(`revision`: 18446744073709551614, `settings`: Fpp.StreamSettings(`quality`: -123, `bitrateKbps`: 4000000001, `fps`: 4000000001, `chroma444`: true, `hdr`: true, `codec`: -123, `cursor`: true, `weakNetwork`: -123, `cinema`: true), `limits`: Fpp.StreamLimits(`codecs`: [-123], `chroma444`: true, `hdr`: true, `maxQuality`: -123), `tracks`: [Fpp.TrackState(`track`: 4000000001, `screen`: -123, `codec`: -123, `chroma444`: true, `hdr`: true, `bit10`: true, `quality`: -123, `fps`: 4000000001, `hardware`: true, `encoder`: "设备🙂", `capture`: "设备🙂")])), "12ae0108feffffffffffffffff0112350885ffffffffffffffff011081d0acf30e1881d0acf30e200128013085ffffffffffffffff0138014085ffffffffffffffff0148011a1b0a0a85ffffffffffffffff01100118012085ffffffffffffffff01224d0881d0acf30e1085ffffffffffffffff011885ffffffffffffffff012001280130013885ffffffffffffffff015081d0acf30e5801620ae8aebee5a487f09f99826a0ae8aebee5a487f09f9982") }
    func testSessionBodyMicrophone() throws { try golden(Fpp.SessionBody.microphone(Fpp.MicrophoneState(`state`: -123)), "1a0b0885ffffffffffffffff01") }
    func testSessionBodyClipboardFiles() throws { try golden(Fpp.SessionBody.clipboardFiles(Fpp.ClipboardPermission(`enabled`: true)), "22020801") }
    func testSessionBodyCapture() throws { try golden(Fpp.SessionBody.capture(Fpp.CaptureControl(`screenId`: -123, `start`: true, `track`: -123)), "2a180885ffffffffffffffff0110011885ffffffffffffffff01") }
    func testSessionBodyStreamRequest() throws { try golden(Fpp.SessionBody.streamRequest(Fpp.StreamRequest(`quality`: -123, `bitrateKbps`: 4000000001, `fps`: 4000000001, `chroma444`: true, `hdr`: true, `codec`: -123, `cursor`: true, `weakNetwork`: -123, `cinema`: true)), "52350885ffffffffffffffff011081d0acf30e1881d0acf30e200128013085ffffffffffffffff0138014085ffffffffffffffff014801") }
    func testSessionBodyDisplay() throws { try golden(Fpp.SessionBody.display(Fpp.DisplayRequest(`op`: Fpp.DisplayOp.setMode(Fpp.SetMode(`id`: -123, `width`: 4000000001, `height`: 4000000001)))), "5a190a170885ffffffffffffffff011081d0acf30e1881d0acf30e") }
    func testSessionBodyMicrophonePolicy() throws { try golden(Fpp.SessionBody.microphonePolicy(Fpp.PolicyRequest(`enabled`: true)), "8201020801") }
    func testSessionBodyControlTurn() throws { try golden(Fpp.SessionBody.controlTurn(Fpp.TurnRequest(`take`: true, `automatic`: true, `ask`: true)), "8a0106080110011801") }
    func testSessionBodyReceiverStats() throws { try golden(Fpp.SessionBody.receiverStats(Fpp.ReceiverStats(`receiveFps`: 0.25, `decodeFps`: 0.25, `renderFps`: 0.25, `decodeDelayMs`: 0.25, `droppedFrames`: 4000000001)), "3a1a0d0000803e150000803e1d0000803e250000803e2881d0acf30e") }
    func testSessionBodyVideoFeedback() throws { try golden(Fpp.SessionBody.videoFeedback(Fpp.VideoFeedback(`ssrc`: 4000000001, `epoch`: 4000000001, `decoded`: 4000000001, `ltr`: [4000000001], `recover`: true, `request`: 4000000001, `rtpTimestamp`: 4000000001)), "42250d01286bee1081d0acf30e1881d0acf30e220581d0acf30e28013081d0acf30e3d01286bee") }
    func testSessionBodyForward() throws { try golden(Fpp.SessionBody.forward(Fpp.Forward(`generation`: 4000000001, `room`: "设备🙂", `mode`: "设备🙂", `tracks`: [Fpp.ForwardedTrack(`index`: 4000000001, `track`: "设备🙂")], `session`: "设备🙂", `key`: Data([0,255,1]), `keyId`: 4000000001, `audio`: "设备🙂")), "c201550881d0acf30e120ae8aebee5a487f09f99821a0ae8aebee5a487f09f998222120881d0acf30e120ae8aebee5a487f09f99822a0ae8aebee5a487f09f9982320300ff013881d0acf30e420ae8aebee5a487f09f9982") }
    func testSessionBodyForwardStatus() throws { try golden(Fpp.SessionBody.forwardStatus(Fpp.ForwardStatus(`generation`: 4000000001, `receiving`: true, `error`: "设备🙂")), "ca01140881d0acf30e10011a0ae8aebee5a487f09f9982") }
    func testSessionBodyCameras() throws { try golden(Fpp.SessionBody.cameras(Fpp.Cameras(`cameras`: [Fpp.CameraInfo(`id`: -123, `name`: "设备🙂", `unavailable`: "设备🙂", `modes`: [Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123)], `owner`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `custom`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `running`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001), `chosenBy`: "设备🙂", `controls`: [Fpp.CameraControl(`control`: -123, `minimum`: -123, `maximum`: -123, `step`: -123, `default`: -123, `value`: -123, `canAuto`: true, `auto`: true)])])), "d201ba020ab7020885ffffffffffffffff01120ae8aebee5a487f09f99821a0ae8aebee5a487f09f998222230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff012a3f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e323f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e3a3f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e420ae8aebee5a487f09f99824a1e0885ffffffffffffffff0110f50118f50120f50128f50130f50138014001") }
    func testSessionBodyCameraRequest() throws { try golden(Fpp.SessionBody.cameraRequest(Fpp.CameraRequest(`op`: Fpp.CameraOp.params(Fpp.SetCameraParams(`camera`: -123, `params`: Fpp.CameraParams(`mode`: Fpp.CameraMode(`width`: 4000000001, `height`: 4000000001, `fpsNumerator`: 4000000001, `fpsDenominator`: 4000000001, `format`: -123), `matrix`: 4000000001, `range`: 4000000001, `bitrateKbps`: 4000000001, `mirror`: true, `quarterTurns`: 4000000001))))), "da014e0a4c0885ffffffffffffffff01123f0a230881d0acf30e1081d0acf30e1881d0acf30e2081d0acf30e2885ffffffffffffffff011081d0acf30e1881d0acf30e2081d0acf30e28013081d0acf30e") }
    func testSessionBodyListen() throws { try golden(Fpp.SessionBody.listen(Fpp.ListenControl(`start`: true)), "e201020801") }
    func testDisplayOpSetMode() throws { try golden(Fpp.DisplayOp.setMode(Fpp.SetMode(`id`: -123, `width`: 4000000001, `height`: 4000000001)), "0a170885ffffffffffffffff011081d0acf30e1881d0acf30e") }
    func testDisplayOpSetScale() throws { try golden(Fpp.DisplayOp.setScale(Fpp.SetScale(`id`: -123, `scale`: 4000000001)), "12110885ffffffffffffffff011081d0acf30e") }
    func testDisplayOpAddVirtual() throws { try golden(Fpp.DisplayOp.addVirtual(Fpp.AddVirtual(`width`: 4000000001, `height`: 4000000001, `scale`: 4000000001)), "1a120881d0acf30e1081d0acf30e1881d0acf30e") }
    func testDisplayOpRemove() throws { try golden(Fpp.DisplayOp.remove(Fpp.RemoveDisplay(`id`: -123)), "220b0885ffffffffffffffff01") }
    func testDisplayOpEnterExclusive() throws { try golden(Fpp.DisplayOp.enterExclusive(Fpp.AddVirtual(`width`: 4000000001, `height`: 4000000001, `scale`: 4000000001)), "2a120881d0acf30e1081d0acf30e1881d0acf30e") }
    func testDisplayOpExitExclusive() throws { try golden(Fpp.DisplayOp.exitExclusive(Fpp.ExitExclusive()), "3200") }
    func testCameraFormatValues() { XCTAssertEqual(Fpp.CameraFormat.allCases.map(\.rawValue), [0,1,2,3]) }
    func testCameraControlKindValues() { XCTAssertEqual(Fpp.CameraControlKind.allCases.map(\.rawValue), [0,1,2,3,4,5,6,7,8,9,10,11,12]) }
    func testPeerRoleValues() { XCTAssertEqual(Fpp.PeerRole.allCases.map(\.rawValue), [0,1,2]) }
    func testTextControlKindValues() { XCTAssertEqual(Fpp.TextControlKind.allCases.map(\.rawValue), [0,1,2,3]) }
    func testSystemCommandValues() { XCTAssertEqual(Fpp.SystemCommand.allCases.map(\.rawValue), [0,1,2,3,4,5]) }
    func testCodecValues() { XCTAssertEqual(Fpp.Codec.allCases.map(\.rawValue), [0,1,2,3]) }
    func testQualityValues() { XCTAssertEqual(Fpp.Quality.allCases.map(\.rawValue), [0,1,2,3,4,5]) }
    func testWeakNetworkValues() { XCTAssertEqual(Fpp.WeakNetwork.allCases.map(\.rawValue), [0,1]) }
    func testDisplayKindValues() { XCTAssertEqual(Fpp.DisplayKind.allCases.map(\.rawValue), [0,1,2,3,4,5]) }
    func testTouchPhaseValues() { XCTAssertEqual(Fpp.TouchPhase.allCases.map(\.rawValue), [0,1,2,3,4]) }
    func testPenPhaseValues() { XCTAssertEqual(Fpp.PenPhase.allCases.map(\.rawValue), [0,1,2,3,4,5,6]) }
}
