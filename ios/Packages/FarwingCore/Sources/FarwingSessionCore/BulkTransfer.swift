import Foundation
import FarwingProtocol

public actor TransferCredit {
    private var limit: UInt64?, waiters: [UUID:(UInt64,CheckedContinuation<Void,Error>)] = [:]
    public private(set) var sent: UInt64 = 0
    private let lock = AsyncMutex()
    public init(initial: UInt64 = UInt64(BulkTransfer.initialWindow)) { limit = initial }
    public func grant(_ bytes: UInt64) {
        guard let previous = limit, bytes > previous else { return }; limit = bytes
        for (id,(needed,_)) in Array(waiters) where needed <= bytes { finish(id,.success(())) }
    }
    public func send(size: Int, write: @escaping @Sendable () async throws -> Void) async throws {
        try await lock.withLock { try await self.perform(size: size,write: write) }
    }
    private func perform(size: Int, write: @Sendable () async throws -> Void) async throws {
        guard (0...BulkTransfer.chunkBytes).contains(size), UInt64.max-sent >= UInt64(size) else { throw WireError.limit("bulk chunk") }
        let next = sent+UInt64(size); try await wait(next); try await write(); sent = next
    }
    private func wait(_ needed: UInt64) async throws {
        try Task.checkCancellation(); guard let limit else { throw OperationError.closed }; if limit >= needed { return }
        let id = UUID(); let timer = Task { try? await sleepMilliseconds(60_000); if !Task.isCancelled { self.finish(id,.failure(OperationError.timeout)) } }; defer { timer.cancel() }
        try await withTaskCancellationHandler(operation: { try await withCheckedThrowingContinuation { waiters[id] = (needed,$0) } }, onCancel: { Task { await self.finish(id,.failure(CancellationError())) } })
    }
    private func finish(_ id: UUID,_ result: Result<Void,Error>) { waiters.removeValue(forKey: id)?.1.resume(with: result) }
    public func close() { limit = nil; for id in Array(waiters.keys) { finish(id,.failure(OperationError.closed)) } }
}
public actor BulkTransfer {
    public static let chunkBytes = 64*1024-64, initialWindow = 4*1024*1024, maxWindow = 64*1024*1024
    private struct Stream: Hashable { let kind: Int32, id: UInt32 }
    private let peer: any PeerMessages
    private var writers: [Stream:TransferCredit] = [:], readers: [Stream:Reader] = [:]
    private var flowHandler: UUID?, chunkHandler: UUID?, closed = false
    public init(peer: any PeerMessages) { self.peer = peer }
    public func start() async throws {
        guard flowHandler == nil, !closed else { return }
        flowHandler = try await peer.on(type: .flow) { [weak self] frame in try await self?.flow(Fpp.FlowControl.decode(frame.body)) }
        do { chunkHandler = try await peer.on(type: .transfer) { [weak self] frame in try await self?.chunk(Fpp.TransferChunk.decode(frame.body)) } }
        catch { if let token = flowHandler { await peer.removeHandler(type: .flow,token: token); flowHandler = nil }; throw error }
    }
    private func flow(_ flow: Fpp.FlowControl) async { if flow.channel == FlowLane.BULK { await writers[Stream(kind: flow.kind,id: flow.stream)]?.grant(flow.credit) } }
    private func chunk(_ chunk: Fpp.TransferChunk) async throws { try await readers[Stream(kind: chunk.kind,id: chunk.stream)]?.offer(chunk) }
    public func writer(kind: Int32, id: UInt32) throws -> Writer {
        let key = Stream(kind: kind,id: id); guard !closed,id != 0,writers[key] == nil else { throw OperationError.unavailable }
        let credit = TransferCredit(); writers[key] = credit; return Writer(kind: kind,id: id,credit: credit,peer: peer,owner: self)
    }
    public func reader(kind: Int32, id: UInt32, window: Int = initialWindow) throws -> Reader {
        let key = Stream(kind: kind,id: id); guard !closed,id != 0,(Self.initialWindow...Self.maxWindow).contains(window),readers[key] == nil else { throw OperationError.unavailable }
        let reader = Reader(kind: kind,id: id,window: window,peer: peer,owner: self); readers[key] = reader; return reader
    }
    private func removeWriter(_ kind: Int32,_ id: UInt32,_ credit: TransferCredit) { let key = Stream(kind: kind,id: id); if writers[key] === credit { writers.removeValue(forKey: key) } }
    private func removeReader(_ reader: Reader) { let key = Stream(kind: reader.kind,id: reader.id); if readers[key] === reader { readers.removeValue(forKey: key) } }
    public func close() async {
        closed = true
        if let flowHandler { await peer.removeHandler(type: .flow,token: flowHandler) }; if let chunkHandler { await peer.removeHandler(type: .transfer,token: chunkHandler) }
        let currentReaders = Array(readers.values), currentWriters = Array(writers.values); readers.removeAll(); writers.removeAll()
        for reader in currentReaders { await reader.close() }; for credit in currentWriters { await credit.close() }
    }
    public struct Writer: Sendable {
        public let kind: Int32, id: UInt32
        fileprivate let credit: TransferCredit, peer: any PeerMessages, owner: BulkTransfer
        public func send(offset: UInt64, data: Data, last: Bool, entry: UInt32 = 0) async throws {
            try await credit.send(size: data.count) { try await peer.send(type: .transfer,message: Fpp.TransferChunk(stream: id,kind: kind,offset: offset,data: data,last: last,entry: entry),channel: FppChannels.BULK) }
        }
        public func close() async { await owner.removeWriter(kind,id,credit); await credit.close() }
    }
    public actor Reader {
        public nonisolated let kind: Int32, id: UInt32
        private let capacity: UInt64, peer: any PeerMessages, owner: BulkTransfer, queue = AsyncQueue<Fpp.TransferChunk>(capacity: 256)
        private var received: UInt64 = 0, deliveredBytes: UInt64 = 0, granted = UInt64(BulkTransfer.initialWindow)
        fileprivate init(kind: Int32,id: UInt32,window: Int,peer: any PeerMessages,owner: BulkTransfer) { self.kind = kind; self.id = id; capacity = UInt64(window); self.peer = peer; self.owner = owner }
        fileprivate func offer(_ chunk: Fpp.TransferChunk) async throws {
            guard chunk.data.count <= BulkTransfer.chunkBytes,UInt64(chunk.data.count) <= granted-received else { await queue.close(WireError.limit("bulk credit exceeded")); return }
            received += UInt64(chunk.data.count); try await queue.send(chunk)
        }
        public func next() async throws -> Fpp.TransferChunk { try await queue.next() }
        public func delivered(_ bytes: Int, last: Bool = false) async throws {
            guard bytes >= 0,UInt64(bytes) <= received-deliveredBytes else { throw WireError.malformed("bulk delivered count") }; deliveredBytes += UInt64(bytes)
            guard UInt64.max-deliveredBytes >= capacity else { throw WireError.limit("bulk credit overflow") }; let proposed = deliveredBytes+capacity
            if last || proposed < granted || proposed-granted < capacity/4 { return }; granted = proposed
            try await peer.send(type: .flow,message: Fpp.FlowControl(channel: Int32(FlowLane.BULK),stream: id,credit: proposed,kind: kind),channel: FppChannels.BULK)
        }
        public func close() async { await owner.removeReader(self); await queue.close() }
    }
}
