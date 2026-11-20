import KanoNaviCore

/// One row of the wide month grid: seven Monday-first places, each a day or,
/// where each month starts on rows of its own, `nil` for a place outside it.
nonisolated struct ScheduleWideWeek: Identifiable, Equatable, Sendable {
    let days: [JapanDate?]

    /// The row's first day, which no other row holds.
    var id: JapanDate {
        days.lazy.compactMap(\.self).first ?? JapanDate(year: 1970, month: 1, day: 1)
    }

    /// Whether the row holds `date`.
    func contains(_ date: JapanDate) -> Bool {
        days.contains(date)
    }

    /// The rows of the months from `first` through `last`: weeks running on
    /// across months from the Monday on or before the first month's 1st to
    /// the Sunday on or after the last month's end, or each month's own
    /// weeks with blank places around it.
    static func rows(from first: JapanDate, through last: JapanDate, runsAcrossMonths: Bool) -> [Self] {
        var months: [JapanDate] = []
        var month = first.firstOfMonth
        while month <= last.firstOfMonth {
            months.append(month)
            month = month.addingMonths(1)
        }
        guard runsAcrossMonths else {
            return months.flatMap { $0.monthWeekLayout.map(ScheduleWideWeek.init(days:)) }
        }
        guard let firstMonth = months.first, let lastMonth = months.last else { return [] }
        var days = firstMonth.addingMonths(-1).monthTail(count: firstMonth.mondayFirstColumn)
        for month in months {
            days += (1...month.daysInMonth).map { JapanDate(year: month.year, month: month.month, day: $0) }
        }
        let trailing = (7 - days.count % 7) % 7
        let next = lastMonth.addingMonths(1)
        days += (0..<trailing).map { JapanDate(year: next.year, month: next.month, day: $0 + 1) }
        return stride(from: 0, to: days.count, by: 7).map { ScheduleWideWeek(days: Array(days[$0..<$0 + 7])) }
    }

    /// The month with the most days in `weeks`, the rows in view. Ties go
    /// to the earlier month.
    static func dominantMonth(of weeks: [Self]) -> JapanDate? {
        // Counted by month index, so no date is made per day.
        var counts: [Int: Int] = [:]
        for week in weeks {
            for case let day? in week.days {
                counts[day.year * 12 + day.month - 1, default: 0] += 1
            }
        }
        guard
            let month = counts.max(by: { lhs, rhs in
                lhs.value == rhs.value ? lhs.key > rhs.key : lhs.value < rhs.value
            })?.key
        else { return nil }
        return JapanDate(year: month / 12, month: month % 12 + 1, day: 1)
    }
}

nonisolated extension JapanDate {
    /// The last `count` days of this date's month.
    fileprivate func monthTail(count: Int) -> [JapanDate] {
        guard count > 0 else { return [] }
        let last = daysInMonth
        return ((last - count + 1)...last).map { JapanDate(year: year, month: month, day: $0) }
    }
}
