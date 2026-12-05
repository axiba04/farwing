import Foundation
import Combine
import FarwingProtocol

struct AppNotice: Identifiable { let id = UUID(); let message: String }
@MainActor final class AppContainer: ObservableObject {
    let preferences: PreferencesStore, repository: FarwingRepository, runtime: WebRtcRuntime, sessions: SessionCoordinator
    @Published private(set) var busy = 0
    @Published var notice: AppNotice?
    init() throws {
        let preferences = try PreferencesStore(), repository = try FarwingRepository(store: preferences), runtime = WebRtcRuntime()
        self.preferences = preferences; self.repository = repository; self.runtime = runtime
        sessions = SessionCoordinator(repository: repository, runtime: runtime)
        _ = try PreferencesStore.downloadsDirectory()
    }
    func perform(_ operation: @escaping @MainActor () async throws -> Void) {
        Task { await run(operation) }
    }
    func run(_ operation: @MainActor () async throws -> Void) async {
        busy += 1; defer { busy -= 1 }
        do { try await operation() } catch is CancellationError {} catch { notice = AppNotice(message: userMessage(error)) }
    }
    func message(_ text: String) { notice = AppNotice(message: text) }
}
