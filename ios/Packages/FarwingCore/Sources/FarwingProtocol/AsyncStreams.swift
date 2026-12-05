import Foundation

/// Multi-subscriber observation without Combine/UIKit. Callers cancel their iterator to unsubscribe.
public final class EventStream<Value: Sendable>: @unchecked Sendable {
    private let lock = NSRecursiveLock()
    private var subscribers: [UUID: AsyncStream<Value>.Continuation] = [:]
    private var ended = false
    private var latest: Value?
    private let replay: Bool
    public init() { replay = false }
    public init(initial: Value) { replay = true; latest = initial }
    public var value: Value? { lock.lock(); defer { lock.unlock() }; return latest }
    public func stream(buffer: Int = 128) -> AsyncStream<Value> {
        precondition(buffer > 0)
        return AsyncStream(bufferingPolicy: .bufferingNewest(buffer)) { continuation in
            let id = UUID()
            continuation.onTermination = { [weak self] _ in self?.remove(id) }
            lock.lock(); defer { lock.unlock() }
            if ended { continuation.finish(); return }
            subscribers[id] = continuation
            if replay, let latest { continuation.yield(latest) }
        }
    }
    /// False means at least one event consumer fell behind. Transports treat that as backpressure failure.
    @discardableResult public func emit(_ value: Value) -> Bool {
        lock.lock(); defer { lock.unlock() }
        if ended { return false }
        if replay { latest = value }
        var accepted = true
        for continuation in Array(subscribers.values) { if case .dropped = continuation.yield(value) { accepted = false } }
        return accepted
    }
    public func finish() {
        lock.lock(); defer { lock.unlock() }
        ended = true
        let values = Array(subscribers.values); subscribers.removeAll()
        for value in values { value.finish() }
    }
    private func remove(_ id: UUID) { lock.lock(); defer { lock.unlock() }; subscribers.removeValue(forKey: id) }
}

public actor AsyncMutex {
    private var locked = false
    private var waiting: [(UUID, CheckedContinuation<Void, Error>)] = []
    public init() {}
    private func acquire() async throws {
        try Task.checkCancellation()
        if !locked { locked = true; return }
        let id = UUID()
        try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in waiting.append((id,c)) }
        }, onCancel: { Task { await self.cancel(id) } })
        if Task.isCancelled { release(); throw CancellationError() }
    }
    private func cancel(_ id: UUID) {
        if let i = waiting.firstIndex(where: { $0.0 == id }) { waiting.remove(at: i).1.resume(throwing: CancellationError()) }
    }
    private func release() { if waiting.isEmpty { locked = false } else { waiting.removeFirst().1.resume() } }
    public func withLock<T: Sendable>(_ work: @Sendable () async throws -> T) async throws -> T {
        try await acquire(); defer { release() }; return try await work()
    }
}

public func sleepMilliseconds(_ ms: Int64) async throws {
    guard ms > 0 else { try Task.checkCancellation(); return }
    try await Task.sleep(nanoseconds: UInt64(min(ms, Int64(UInt64.max / 1_000_000))) * 1_000_000)
}
public enum OperationError: Error, Equatable, Sendable { case timeout, closed, unavailable, overflow }

/// The operation must cooperate with cancellation (all package network/queue adapters do).
public func withTimeout<T: Sendable>(_ milliseconds: Int64, operation: @escaping @Sendable () async throws -> T) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await operation() }
        group.addTask { try await sleepMilliseconds(milliseconds); throw OperationError.timeout }
        defer { group.cancelAll() }; return try await group.next()!
    }
}

/// Cancellation-safe completion used by callback based Apple APIs.
public final class OnceContinuation<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Value, Error>?
    public init(_ continuation: CheckedContinuation<Value, Error>) { self.continuation = continuation }
    @discardableResult public func finish(_ result: Result<Value, Error>) -> Bool {
        lock.lock(); let current = continuation; continuation = nil; lock.unlock()
        current?.resume(with: result); return current != nil
    }
}
