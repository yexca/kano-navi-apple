/// Waits for a condition that another task makes true, bounded by time
/// rather than by turns: a wait counted in turns or yields can run out before
/// a busy machine schedules that task, which made these tests fail under load.
enum Eventually {
    /// Polls `condition` on the caller's actor until it holds or `timeout`
    /// passes, and says whether it held. A met condition returns at once, so
    /// the generous default costs nothing in a passing run.
    @discardableResult
    static func wait(
        timeout: Duration = .seconds(10), isolation: isolated (any Actor)? = #isolation,
        until condition: () async -> Bool
    ) async -> Bool {
        let deadline = ContinuousClock.now + timeout
        while await condition() == false {
            guard ContinuousClock.now < deadline else { return false }
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(1))
        }
        return true
    }
}
