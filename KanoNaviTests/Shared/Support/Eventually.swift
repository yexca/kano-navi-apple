/// Waits for a condition that another task makes true, bounded by time
/// rather than by turns, as `KanoNaviCoreTests` does: an unbounded wait for
/// a condition a regression never meets would hold the run until the
/// suite's time limit, or past it when the work it waits on ignores
/// cancellation.
enum Eventually {
    /// Polls `condition` on the caller's actor until it holds or `timeout`
    /// passes, and says whether it held. A met condition returns at once, so
    /// the generous default costs nothing in a passing run.
    @discardableResult
    static func wait(
        timeout: Duration = .seconds(10), isolation: isolated (any Actor)? = #isolation,
        until condition: () async throws -> Bool
    ) async rethrows -> Bool {
        let deadline = ContinuousClock.now + timeout
        while try await condition() == false {
            guard ContinuousClock.now < deadline, Task.isCancelled == false else { return false }
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(1))
        }
        return true
    }
}
