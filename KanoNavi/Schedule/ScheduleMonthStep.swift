import KanoNaviCore

/// A move between months from the wide layout's ‹ Today › controls and the
/// View menu's commands.
nonisolated enum ScheduleMonthStep: Equatable, Sendable {
    case previous
    case today
    case next

    /// The first day of the month the step shows from `month`.
    func target(from month: JapanDate, today: JapanDate) -> JapanDate {
        switch self {
        case .previous: month.addingMonths(-1)
        case .today: today.firstOfMonth
        case .next: month.addingMonths(1)
        }
    }

    /// The day whose week the wide month grid scrolls to the top for the
    /// step from `month`: today itself, or the 1st of the month before or
    /// after.
    func scrollDate(from month: JapanDate, today: JapanDate) -> JapanDate {
        self == .today ? today : target(from: month, today: today)
    }
}
