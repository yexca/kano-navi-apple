import KanoNaviCore

/// A sale period's bar in one row of the wide month grid: the columns it
/// covers there, its lane under the day numbers, and whether it runs on from
/// the row before or into the row after.
nonisolated struct ScheduleWideBar: Identifiable, Equatable, Sendable {
    let period: ScheduleSalePeriod
    let columns: ClosedRange<Int>
    let lane: Int
    let continuesBefore: Bool
    let continuesAfter: Bool

    var id: String { period.id }

    /// The bars of `periods` in a row of days, each in the lowest lane free
    /// across its columns, earlier openings first.
    static func bars(of periods: [ScheduleSalePeriod], in days: [JapanDate?]) -> [Self] {
        var laneEnds: [Int] = []
        var bars: [Self] = []
        for period in periods {
            guard let columns = period.columns(in: days),
                let first = days[columns.lowerBound], let last = days[columns.upperBound]
            else { continue }
            let lane = laneEnds.firstIndex { $0 < columns.lowerBound } ?? laneEnds.count
            if lane == laneEnds.count {
                laneEnds.append(columns.upperBound)
            } else {
                laneEnds[lane] = columns.upperBound
            }
            bars.append(
                ScheduleWideBar(
                    period: period, columns: columns, lane: lane, continuesBefore: period.start < first,
                    continuesAfter: period.end > last))
        }
        return bars
    }
}
