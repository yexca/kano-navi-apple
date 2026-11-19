import KanoNaviCore

/// A loaded month's entries by day, built once from its events so a
/// calendar cell never filters the month's events itself. A new value is
/// made for each read, so views compare it by identity.
nonisolated final class ScheduleMonthDays: Sendable {
    /// The month's first day.
    let month: JapanDate
    private let days: [JapanDate: [ScheduleDayEntry]]
    /// The month's sales open across several days, for the wide month
    /// grid's bars.
    let salePeriods: [ScheduleSalePeriod]

    init(month: JapanDate, events: [ScheduleEvent]) {
        self.month = month
        days = ScheduleDayEntry.index(of: events, in: month)
        salePeriods = ScheduleSalePeriod.periods(of: events)
    }

    /// The days of this month that have entries, in order.
    var datesWithEntries: [JapanDate] {
        days.keys.sorted()
    }

    /// The entries on a day of this month, sorted for display.
    func entries(on date: JapanDate) -> [ScheduleDayEntry] {
        days[date] ?? []
    }
}
