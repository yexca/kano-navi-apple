import KanoNaviCore

/// The wide month grid's rows for a run of months, with the row holding
/// each day, so finding a day's row or the rows in view never scans them.
/// Built once for the months the grid can show, not on every update.
nonisolated struct ScheduleWideWeekRows: Sendable {
    let rows: [ScheduleWideWeek]
    private let rowOfDay: [JapanDate: Int]

    static let empty = ScheduleWideWeekRows(rows: [])

    init(rows: [ScheduleWideWeek]) {
        self.rows = rows
        var rowOfDay: [JapanDate: Int] = [:]
        rowOfDay.reserveCapacity(rows.count * 7)
        for (index, row) in rows.enumerated() {
            for day in row.days {
                if let day { rowOfDay[day] = index }
            }
        }
        self.rowOfDay = rowOfDay
    }

    /// The rows of `months`, the first days of a run of months in order.
    init(months: [JapanDate], runsAcrossMonths: Bool) {
        guard let first = months.first, let last = months.last else {
            self.init(rows: [])
            return
        }
        self.init(rows: ScheduleWideWeek.rows(from: first, through: last, runsAcrossMonths: runsAcrossMonths))
    }

    /// The row holding `date`, for scrolling to it.
    func row(containing date: JapanDate) -> ScheduleWideWeek? {
        rowOfDay[date].map { rows[$0] }
    }

    /// The rows named by `ids`, the rows' first days, such as the rows in
    /// view.
    func rows(withIDs ids: some Sequence<JapanDate>) -> [ScheduleWideWeek] {
        ids.compactMap { rowOfDay[$0].map { rows[$0] } }
    }

    /// The `count` rows in view once the row named `id` is scrolled to the
    /// top, or as far up as the last rows go.
    func rows(from id: JapanDate, count: Int) -> [ScheduleWideWeek] {
        guard let row = rowOfDay[id] else { return [] }
        return Array(rows[max(0, min(row, rows.count - count))...].prefix(count))
    }
}
