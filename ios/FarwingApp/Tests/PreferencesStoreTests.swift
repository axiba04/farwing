import XCTest
import Foundation
import FarwingProtocol
@testable import Farwing

private final class MemorySecrets: SecureStore {
    var values: [String: Data] = [:]
    var failWrites = false
    func read(_ account: String) -> Data? { values[account] }
    func write(_ data: Data, account: String) throws { if failWrites { throw AppFailure("write failed") }; values[account] = data }
}
@MainActor final class PreferencesStoreTests: XCTestCase {
    private func temporary() throws -> URL { let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true); addTeardownBlock { try? FileManager.default.removeItem(at: url) }; return url }
    func testIdentitySurvivesReopen() throws { let folder = try temporary(), secrets = MemorySecrets(), first = try PreferencesStore(directory: folder, keychain: secrets), next = try PreferencesStore(directory: folder, keychain: secrets); XCTAssertEqual(first.state.seed, next.state.seed); XCTAssertEqual(first.state.installationId, next.state.installationId); XCTAssertEqual(secrets.values["device-seed"]?.count, 32) }
    func testJsonNeverStoresSeedOrTokens() throws {
        let folder = try temporary(), secrets = MemorySecrets(), store = try PreferencesStore(directory: folder, keychain: secrets)
        try store.update { $0.credentials = Credentials(access: "secret-token"); $0.remote.showNetworkHud = true }
        let disk = try WireJson.decode(AppPreferences.self, from: Data(contentsOf: folder.appendingPathComponent("preferences.json")))
        XCTAssertTrue(disk.seed.isEmpty); XCTAssertNil(disk.credentials.access); XCTAssertTrue(disk.remote.showNetworkHud)
        let reopened = try PreferencesStore(directory: folder, keychain: secrets); XCTAssertEqual(reopened.state.credentials.access, "secret-token")
    }
    func testMigratesOldJsonIdentityAndCredentials() throws {
        let folder = try temporary(), secrets = MemorySecrets(), key = FarwingCrypto.DeviceKey.generate()
        let old = AppPreferences(installationId: "old", seed: FarwingCrypto.base64Url(key.seed()), credentials: Credentials(access: "legacy"))
        try WireJson.encode(old).write(to: folder.appendingPathComponent("preferences.json"))
        let store = try PreferencesStore(directory: folder, keychain: secrets); XCTAssertEqual(try store.state.deviceKey().deviceId, key.deviceId); XCTAssertEqual(store.state.credentials.access, "legacy"); XCTAssertNotNil(secrets.values["device-seed"])
    }
    func testMissingKeychainNeverSilentlyReplacesIdentity() throws { let folder = try temporary(), secrets = MemorySecrets(); _ = try PreferencesStore(directory: folder, keychain: secrets); secrets.values["device-seed"] = nil; XCTAssertThrowsError(try PreferencesStore(directory: folder, keychain: secrets)) }
    func testWriteFailureDoesNotPublishState() throws { let folder = try temporary(), secrets = MemorySecrets(), store = try PreferencesStore(directory: folder, keychain: secrets); let before = store.state; secrets.failWrites = true; XCTAssertThrowsError(try store.update { $0.alias = "changed" }); XCTAssertEqual(store.state, before) }
    func testCannotReplaceIdentityThroughPreferences() throws { let store = try PreferencesStore(directory: temporary(), keychain: MemorySecrets()); XCTAssertThrowsError(try store.update { $0.seed = "new" }); XCTAssertThrowsError(try store.update { $0.installationId = "new" }) }
    func testCredentialsAreBoundToServerAfterInterruptedWrite() throws {
        let folder = try temporary(), secrets = MemorySecrets(), store = try PreferencesStore(directory: folder, keychain: secrets)
        try store.update { $0.server = .init(address: "https://one", mode: .system); $0.credentials.access = "one-token" }
        var disk = store.state; disk.seed = ""; disk.credentials = Credentials(); disk.server = .init(address: "https://two", mode: .system)
        try WireJson.encode(disk).write(to: folder.appendingPathComponent("preferences.json"))
        let reopened = try PreferencesStore(directory: folder, keychain: secrets); XCTAssertNil(reopened.state.credentials.access)
    }
}
