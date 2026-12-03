import KanoNaviCore

/// Holds every month load until the test answers it, in any order. A test
/// that runs into its time limit while it waits here cancels every load, so
/// it fails instead of hanging the run.
actor HeldMonthLoader {
    private(set) var requests: [JapanDate] = []
    private var held: [Int: CheckedContinuation<ScheduleMonthResult, any Error>] = [:]
    private var waiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    private var isClosed = false

    func load(_ month: JapanDate) async throws -> ScheduleMonthResult {
        guard isClosed == false else { throw APIError.cancelled }
        let index = requests.count
        requests.append(month)
        return try await withCheckedThrowingContinuation { continuation in
            held[index] = continuation
            for waiter in waiters where waiter.count <= requests.count {
                waiter.continuation.resume()
            }
            waiters.removeAll { $0.count <= requests.count }
        }
    }

    /// Returns once `count` loads have been asked for.
    func waitForRequests(_ count: Int) async {
        await withTaskCancellationHandler {
            guard requests.count < count, isClosed == false else { return }
            await withCheckedContinuation { waiters.append((count, $0)) }
        } onCancel: {
            Task { await close() }
        }
    }

    /// The value of a task that may wait for loads held here.
    nonisolated func value<Value: Sendable>(of task: Task<Value, Never>) async -> Value {
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            Task { await close() }
        }
    }

    /// Answers the load asked for at `index`, counted from 0.
    func answer(_ index: Int, with result: Result<ScheduleMonthResult, APIError>) {
        held.removeValue(forKey: index)?.resume(with: result.mapError { $0 as any Error })
    }

    /// Cancels every load not answered yet but the one at `kept`, so no task
    /// outlives its test.
    func cancelRest(except kept: Int? = nil) {
        for (index, continuation) in held where index != kept {
            continuation.resume(throwing: APIError.cancelled)
            held[index] = nil
        }
    }

    private func close() {
        isClosed = true
        cancelRest()
        for waiter in waiters {
            waiter.continuation.resume()
        }
        waiters.removeAll()
    }
}
