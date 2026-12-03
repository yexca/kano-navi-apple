import Foundation

/// Holds a check or sync at one point of its run, so a test can act while
/// it waits there.
nonisolated struct CheckpointPause: Sendable {
    enum Point: Sendable {
        case authorization, dashboardRead, calendarRead, cachedDashboard, baselineLoad, baselineSave, alert,
            pendingReminders, reminder
    }

    let point: Point
    private let arrival = TestGate()
    private let release = TestGate()

    init(at point: Point) {
        self.point = point
    }

    /// Waits for `resume()` when `current` is the point to hold at.
    func pass(_ current: Point) async {
        guard current == point else { return }
        await arrival.open()
        try? await release.wait()
    }

    /// Returns once the check waits at `point`.
    func arrived() async throws {
        try await arrival.wait()
    }

    func resume() async {
        await release.open()
    }
}
