import XCTest
import FarwingProtocol
@testable import Farwing

final class AppModelsTests: XCTestCase {
    func testStartupRequiresServerThenLogin() { var p = AppPreferences(installationId: "i", seed: ""); XCTAssertEqual(startupRoute(p), .server); p.server = .init(address: "https://host", mode: .system); XCTAssertEqual(startupRoute(p), .login); p.credentials.access = "token"; XCTAssertEqual(startupRoute(p), .home) }
    func testLanModeDoesNotRequireCredentials() { var p = AppPreferences(installationId: "i", seed: ""); p.lanOnly = true; XCTAssertEqual(startupRoute(p), .home) }
    func testExpiredGuestReturnsToLogin() { let p = AppPreferences(installationId: "i", seed: "", server: .init(address: "https://host", mode: .system), credentials: .init(guest: "expired", guestExpiresAt: 1)); XCTAssertEqual(startupRoute(p), .login) }
    func testAssistUsesNineAsciiDigits() { XCTAssertEqual(assistDigits("１２34 567-89012"), "345678901"); XCTAssertEqual(formatAssistId("123456789"), "123 456 789"); XCTAssertEqual(formatAssistId("12"), "12") }
    func testDirectAddressAndPorts() throws { XCTAssertEqual(try directAddress(" [fe80::1] "), "fe80::1"); XCTAssertEqual(try directAddress("host.local"), "host.local"); XCTAssertEqual(try directPort(""), 28890); XCTAssertEqual(try directPort("65535"), 65535) }
    func testInvalidDirectAddresses() { for value in ["", "https://host", "user@host", "host/path", "host:123", "bad host", "[broken"] { XCTAssertThrowsError(try directAddress(value), value) }; for port in ["0", "65536", "-1", "port"] { XCTAssertThrowsError(try directPort(port)) } }
    func testKnownHostsDeduplicateAndCap() { let old = (0..<101).map { KnownLanHost(deviceId: String($0), publicKey: "key", name: "old", address: "old", port: 1, seenAt: Int64($0)) }; let fresh = KnownLanHost(deviceId: "100", publicKey: "key", name: "new", address: "new", port: 2, seenAt: 500); let merged = mergeKnownHosts(old, [fresh]); XCTAssertEqual(merged.count, 100); XCTAssertEqual(merged.first, fresh); XCTAssertEqual(Set(merged.map(\.deviceId)).count, 100) }
    func testToolOrderIsBackwardCompatible() { XCTAssertEqual(orderedTools(["SHUTDOWN", "UNKNOWN", "SHUTDOWN"]).first, .shutdown); XCTAssertEqual(orderedTools([]), DeviceTool.allCases); XCTAssertEqual(orderedTools(["SHUTDOWN"]).count, 6) }
    func testUnavailableWakeAndOfflineTools() { let device = API.Device(status: "offline", wolSupported: true); XCTAssertTrue(available(device, .wake)); XCTAssertFalse(available(device, .files)); XCTAssertFalse(available(API.Device(status: "online", wolSupported: true), .wake)) }
}
