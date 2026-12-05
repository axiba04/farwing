import Foundation
import FarwingProtocol
import FarwingSessionCore

/// UIKit events must keep their order across actor awaits, especially down / cancel / up.
@MainActor final class SessionInputQueue {
    private var tail: Task<Void, Never>?
    private var pending = 0
    private var generation = 0
    private var work: [UUID: Task<Void, Never>] = [:]
    private let input: RemoteInputEngine
    var onError: ((String) -> Void)?
    private var lastError: TimeInterval = -.infinity
    init(_ input: RemoteInputEngine) { self.input = input }
    func send(_ operation: @escaping @Sendable (RemoteInputEngine) async throws -> Void) {
        guard pending < 256 else { release(); onError?("输入队列繁忙，已释放按键，请稍候"); return }
        let before = tail, input = input, revision = generation, id = UUID(); pending += 1
        let job = Task { [weak self] in
            await before?.value
            guard let self else { return }
            defer { work[id] = nil; if revision == generation { pending -= 1 } }
            guard revision == generation, !Task.isCancelled else { return }
            do { try await operation(input) }
            catch { if !Task.isCancelled && ProcessInfo.processInfo.systemUptime - lastError >= 8 { lastError = ProcessInfo.processInfo.systemUptime; onError?(userMessage(error)) } }
        }
        work[id] = job; tail = job
    }
    func release() {
        generation += 1; pending = 0; work.values.forEach { $0.cancel() }; work.removeAll()
        let input = input
        tail = Task { try? await input.setControl(false) }
    }
    func drain() async { await tail?.value }
}
