import Foundation
import Combine
import Security
import FarwingProtocol

@MainActor final class PreferencesStore: ObservableObject {
    @Published private(set) var state: AppPreferences
    private let file: URL
    private let keychain: any SecureStore
    private struct StoredCredentials: Codable { let server: ServerConfiguration?; let credentials: Credentials }
    init(directory: URL? = nil, keychain: any SecureStore = KeychainStore()) throws {
        let directory = try directory ?? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("Farwing", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        file = directory.appendingPathComponent("preferences.json"); self.keychain = keychain
        let exists = FileManager.default.fileExists(atPath: file.path)
        var value: AppPreferences
        if exists { value = try WireJson.decode(AppPreferences.self, from: Data(contentsOf: file)) }
        else { value = AppPreferences(installationId: UUID().uuidString.lowercased(), seed: "") }
        let seed: Data
        if let stored = try keychain.read("device-seed") { seed = stored }
        else if !value.seed.isEmpty { seed = try FarwingCrypto.decodeBase64Url(value.seed); try keychain.write(seed, account: "device-seed") }
        else if !exists { seed = FarwingCrypto.DeviceKey.generate().seed(); try keychain.write(seed, account: "device-seed") }
        else { throw KeychainFailure(errSecItemNotFound) }
        _ = try FarwingCrypto.DeviceKey.fromSeed(seed)
        value.seed = FarwingCrypto.base64Url(seed)
        if let credentials = try keychain.read("credentials") {
            if let stored = try? WireJson.decode(StoredCredentials.self, from: credentials) { value.credentials = stored.server == value.server ? stored.credentials : Credentials() }
            else { value.credentials = try WireJson.decode(Credentials.self, from: credentials) }
        }
        try keychain.write(WireJson.encode(StoredCredentials(server: value.server, credentials: value.credentials)), account: "credentials")
        state = value
        try persist(value)
    }
    @discardableResult func update(_ change: (inout AppPreferences) -> Void) throws -> AppPreferences {
        var next = state; change(&next)
        guard next.seed == state.seed, next.installationId == state.installationId else { throw WireError.malformed("设备身份不可在偏好更新中替换") }
        try keychain.write(WireJson.encode(StoredCredentials(server: next.server, credentials: next.credentials)), account: "credentials")
        do { try persist(next) }
        catch { try? keychain.write(WireJson.encode(StoredCredentials(server: state.server, credentials: state.credentials)), account: "credentials"); throw error }
        state = next; return next
    }
    private func persist(_ preferences: AppPreferences) throws {
        var disk = preferences; disk.seed = ""; disk.credentials = Credentials()
        try WireJson.encode(disk).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
    static func downloadsDirectory() throws -> URL {
        let directory = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("Farwing", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true); return directory
    }
}
