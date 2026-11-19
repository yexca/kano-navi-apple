import KanoNaviCore

/// A request for the wide month grid to bring a day's week to the top, from
/// ‹ Today ›, a View menu command, or a link. Each request is new, so asking
/// for the same day again scrolls again.
nonisolated struct ScheduleWideScrollRequest: Equatable, Sendable {
    let date: JapanDate
    let serial: Int

    /// The next request, for `date`.
    func next(_ date: JapanDate) -> Self {
        ScheduleWideScrollRequest(date: date, serial: serial + 1)
    }
}
