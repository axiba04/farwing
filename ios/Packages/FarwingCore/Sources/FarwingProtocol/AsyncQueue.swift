import Foundation

/// Bounded FIFO with cancellation and timeouts. Used for lossless protocol streams.
public actor AsyncQueue<Value: Sendable> {
    private let capacity: Int
    private var values: [Value] = []
    private var receivers: [(UUID, CheckedContinuation<Value,Error>)] = []
    private var senders: [(UUID, Value, CheckedContinuation<Void,Error>)] = []
    private var failure: Error?
    public init(capacity: Int) { precondition(capacity > 0); self.capacity = capacity }
    public func send(_ value: Value) async throws {
        try Task.checkCancellation(); if let failure { throw failure }
        if !receivers.isEmpty { receivers.removeFirst().1.resume(returning: value); return }
        if values.count < capacity { values.append(value); return }
        let id = UUID()
        try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { senders.append((id,value,$0)) }
        }, onCancel: { Task { await self.cancelSender(id) } })
    }
    public func next(timeoutMs: Int64? = 60_000) async throws -> Value {
        try Task.checkCancellation(); if let failure { throw failure }
        if !values.isEmpty { let value = values.removeFirst(); admit(); return value }
        let id = UUID()
        let timeout: Task<Void,Never>? = timeoutMs.map { delay in Task { try? await sleepMilliseconds(delay); if !Task.isCancelled { self.cancelReceiver(id,error: OperationError.timeout) } } }
        defer { timeout?.cancel() }
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { receivers.append((id,$0)) }
        }, onCancel: { Task { await self.cancelReceiver(id,error: CancellationError()) } })
    }
    public func close(_ error: Error = OperationError.closed) {
        guard failure == nil else { return }; failure = error; values.removeAll()
        let r = receivers, s = senders; receivers.removeAll(); senders.removeAll()
        for (_,c) in r { c.resume(throwing: error) }; for (_,_,c) in s { c.resume(throwing: error) }
    }
    /// Nonblocking offer for idempotent completion notifications.
    @discardableResult public func offer(_ value: Value) -> Bool {
        guard failure == nil else { return false }
        if !receivers.isEmpty { receivers.removeFirst().1.resume(returning: value); return true }
        guard values.count < capacity else { return false }; values.append(value); return true
    }
    private func admit() { if !senders.isEmpty { let (_,v,c) = senders.removeFirst(); values.append(v); c.resume() } }
    private func cancelReceiver(_ id: UUID, error: Error) { if let i = receivers.firstIndex(where: { $0.0 == id }) { receivers.remove(at: i).1.resume(throwing: error) } }
    private func cancelSender(_ id: UUID) { if let i = senders.firstIndex(where: { $0.0 == id }) { senders.remove(at: i).2.resume(throwing: CancellationError()) } }
}
