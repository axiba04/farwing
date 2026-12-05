import XCTest
import Foundation
@testable import FarwingProtocol

final class AppPreferencesTests: XCTestCase {
    func testLegacyJsonDefaultsAndUnknownFields() throws {
        let prefs = try WireJson.decode(AppPreferences.self,from: Data(#"{"installationId":"id","seed":"seed","future":true,"remote":{"toolbarVisibility":"ALWAYS"}}"#.utf8))
        XCTAssertFalse(prefs.remote.showNetworkHud); XCTAssertTrue(prefs.remote.lowLatencyDecoder)
        XCTAssertFalse(prefs.remote.fillScreen); XCTAssertTrue(prefs.remote.pinchToZoom)
        XCTAssertEqual(prefs.remote.toolbarDockEdge,"RIGHT"); XCTAssertEqual(prefs.remote.toolbarDockRatio,0)
        XCTAssertEqual(prefs.remote.toolbarVisibility,.neverHide); XCTAssertTrue(prefs.deviceDisplayPrefs.isEmpty)
        XCTAssertEqual(try WireJson.decode(AppPreferences.self,from: WireJson.encode(prefs)),prefs)
        XCTAssertFalse(prefs.description.contains("seed"))
    }
    func testSixtyFourDeviceLruSurvivesPersistenceAndRetainsUnchangedFields() throws {
        var prefs = AppPreferences(installationId: "id",seed: "secret")
        for index in 0..<64 { prefs.updateDeviceDisplayPref("d\(index)") { $0.fps = UInt32(30+index); $0.screenId = index } }
        prefs.updateDeviceDisplayPref("d0") { $0.scale = 150 }
        prefs = try WireJson.decode(AppPreferences.self,from: WireJson.encode(prefs))
        prefs.updateDeviceDisplayPref("d64") { $0.width = 1920 }
        XCTAssertEqual(prefs.deviceDisplayPrefs.count,64); XCTAssertNil(prefs.deviceDisplayPrefs["d1"])
        XCTAssertEqual(prefs.deviceDisplayPrefs["d0"]?.fps,30); XCTAssertEqual(prefs.deviceDisplayPrefs["d0"]?.screenId,0)
        let before = prefs; prefs.updateDeviceDisplayPref(" ") { $0.scale = 200 }; XCTAssertEqual(prefs,before)
    }
    func testEffectiveDisplayAndSingleCursorDefaults() {
        var prefs = AppPreferences(installationId: "id",seed: "seed")
        prefs.remote.fps = 60; prefs.remote.quality = .custom; prefs.remote.customBitrateKbps = 15_500; prefs.remote.fillScreen = true
        prefs.updateDeviceDisplayPref("host") { $0.fps = 120; $0.customBitrateKbps = 100; $0.fillScreen = false }
        let display = prefs.effectiveDisplay("host"); XCTAssertEqual(display.fps,120); XCTAssertEqual(display.customBitrateKbps,500); XCTAssertFalse(display.fillScreen)
        XCTAssertTrue(prefs.effectiveDisplay(nil).fillScreen); XCTAssertEqual(prefs.effectiveStream("host").bitrateKbps,500)
        for mode in ["DIRECT_TOUCH","POINTER_MOUSE","TRACKPAD","IMMERSIVE_MOUSE"] {
            prefs.remote.inputMode = mode; XCTAssertTrue(prefs.remote.stream().cursor); XCTAssertTrue(prefs.remote.stream(watchOnly: true).cursor)
        }
        prefs.remote.quality = .auto; XCTAssertEqual(prefs.effectiveStream(nil).bitrateKbps,0)
    }
    func testKeySubstitutionReleaseUsesOriginalMapping() {
        var mapper = HidKeyMapper(substitutions: .init(rightAltAsEscape: true))
        XCTAssertEqual(mapper.event(physical: 1,usage: HidKeyMap.RIGHT_ALT,down: true)?.usage,HidKeyMap.ESCAPE)
        mapper.substitutions = .init()
        XCTAssertEqual(mapper.event(physical: 1,usage: HidKeyMap.RIGHT_ALT,down: false)?.usage,HidKeyMap.ESCAPE)
        XCTAssertNil(mapper.event(physical: 1,usage: HidKeyMap.RIGHT_ALT,down: false))
        _ = mapper.event(physical: 2,usage: HidKeyMap.keyboard(0xe0),down: true); _ = mapper.event(physical: 3,usage: HidKeyMap.keyboard(4),down: true)
        XCTAssertEqual(mapper.releaseAll().map(\.usage),[HidKeyMap.keyboard(4),HidKeyMap.keyboard(0xe0)])
    }
}
