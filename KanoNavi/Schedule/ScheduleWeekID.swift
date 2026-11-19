import KanoNaviCore

/// The identity of a week in the grid months, its first day, kept apart
/// from the months' own identities.
nonisolated struct ScheduleWeekID: Hashable, Sendable {
    let firstDay: JapanDate
}
