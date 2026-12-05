import XCTest
import FarwingProtocol

final class ConcurrencyTests: XCTestCase {
    func testQueueCancellationDoesNotConsumeNextMessage() async throws {
        let queue = AsyncQueue<Int>(capacity: 1)
        let waiting = Task { try await queue.next(timeoutMs: nil) }
        waiting.cancel()
        do { _ = try await waiting.value; XCTFail("Cancelled receiver completed") } catch { XCTAssertTrue(error is CancellationError) }
        try await queue.send(7)
        let received = try await queue.next(); XCTAssertEqual(received,7)
        do { _ = try await queue.next(timeoutMs: 5); XCTFail("Empty queue did not time out") } catch { XCTAssertEqual(error as? OperationError,.timeout) }
        await queue.close()
        do { try await queue.send(8); XCTFail("Closed queue accepted data") } catch { XCTAssertEqual(error as? OperationError,.closed) }
    }
    func testCancelledBlockedSenderDoesNotLeakValue() async throws {
        let queue = AsyncQueue<Int>(capacity: 1); try await queue.send(1)
        let sender = Task { try await queue.send(2) }; sender.cancel()
        do { try await sender.value; XCTFail("Cancelled sender completed") } catch { XCTAssertTrue(error is CancellationError) }
        let first = try await queue.next(); XCTAssertEqual(first,1)
        let offered = await queue.offer(3); XCTAssertTrue(offered)
        let third = try await queue.next(); XCTAssertEqual(third,3)
    }
    func testMutexSerializesSuspendingOperations() async throws {
        let mutex = AsyncMutex(), counter = Counter()
        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<30 {
                group.addTask {
                    try await mutex.withLock {
                        let old = await counter.value
                        await Task.yield()
                        await counter.set(old+1)
                    }
                }
            }
            try await group.waitForAll()
        }
        let count = await counter.value; XCTAssertEqual(count,30)
    }
    func testEventStreamReplaysAndKeepsSubscribersIndependent() async {
        let events = EventStream<Int>(initial: 1)
        var first = events.stream().makeAsyncIterator(), second = events.stream().makeAsyncIterator()
        let a = await first.next(), b = await second.next(); XCTAssertEqual(a,1); XCTAssertEqual(b,1)
        events.emit(2)
        let nextA = await first.next(), nextB = await second.next(); XCTAssertEqual(nextA,2); XCTAssertEqual(nextB,2)
        events.finish(); let end = await first.next(); XCTAssertNil(end)
    }
}

private actor Counter {
    private(set) var value = 0
    func set(_ value: Int) { self.value = value }
}
