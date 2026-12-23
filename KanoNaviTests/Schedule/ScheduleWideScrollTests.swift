import KanoNaviCore
import SwiftUI
import Testing

@testable import KanoNavi

/// The wide month grid's rows, the month named as it scrolls, and where the
/// commands scroll to.
struct ScheduleWideScrollTests {
    private func day(_ month: Int, _ day: Int, year: Int = 2026) -> JapanDate {
        JapanDate(year: year, month: month, day: day)
    }

    // MARK: Rows

    @Test func weeksRunOnAcrossMonthsWithoutGaps() {
        let rows = ScheduleWideWeek.rows(from: day(11, 1), through: day(12, 1), runsAcrossMonths: true)
        let days = rows.flatMap(\.days).compactMap(\.self)

        #expect(rows.first?.days.first == day(10, 26))
        #expect(rows.last?.days.last == day(1, 3, year: 2027))
        #expect(rows.allSatisfy { $0.days.count == 7 && $0.days.allSatisfy { $0 != nil } })
        #expect(zip(days, days.dropFirst()).allSatisfy { $0.addingDays(1) == $1 })
        #expect(Set(rows.map(\.id)).count == rows.count)
    }

    @Test func monthsStartRowsOfTheirOwnWhenWeeksDoNotRunOn() {
        let rows = ScheduleWideWeek.rows(from: day(11, 1), through: day(12, 1), runsAcrossMonths: false)

        #expect(rows.count == 11)
        #expect(rows[0].days == Array(repeating: nil, count: 6) + [day(11, 1)])
        #expect(rows[5].days == [day(11, 30)] + Array(repeating: nil, count: 6))
        #expect(rows[6].days.first == day(11, 30) ? false : rows[6].days.contains(day(12, 1)))
        #expect(Set(rows.map(\.id)).count == rows.count)
    }

    @Test(arguments: [true, false])
    func indexFindsEachDaysRow(runsAcrossMonths: Bool) {
        let rows = ScheduleWideWeekRows(
            months: [day(1, 1), day(2, 1), day(3, 1)], runsAcrossMonths: runsAcrossMonths)
        let days = rows.rows.flatMap(\.days).compactMap(\.self)

        #expect(days.count > 80)
        for date in days {
            #expect(rows.row(containing: date)?.contains(date) == true)
        }
        #expect(rows.row(containing: day(6, 1)) == nil)
    }

    @Test func rowsInViewAreFoundByTheirIDs() {
        let rows = ScheduleWideWeekRows(months: [day(11, 1), day(12, 1)], runsAcrossMonths: true)
        let ids = rows.rows[2...4].map(\.id)

        #expect(rows.rows(withIDs: ids) == Array(rows.rows[2...4]))
        #expect(rows.rows(withIDs: [day(1, 1, year: 1999)]).isEmpty)
    }

    @Test(arguments: [(0, 0), (4, 4), (8, 6)])
    func rowsInViewStartAtTheRowScrolledTo(scrolledTo: Int, first: Int) {
        let rows = ScheduleWideWeekRows(months: [day(11, 1), day(12, 1)], runsAcrossMonths: false)

        #expect(rows.rows.count == 11)
        #expect(rows.rows(from: rows.rows[scrolledTo].id, count: 5) == Array(rows.rows[first..<first + 5]))
    }

    @Test func rowsInViewAreAsManyAsThereAre() {
        let rows = ScheduleWideWeekRows(months: [day(11, 1)], runsAcrossMonths: false)

        #expect(rows.rows(from: rows.rows[2].id, count: 20) == rows.rows)
        #expect(rows.rows(from: day(1, 1, year: 1999), count: 5).isEmpty)
    }

    // MARK: Month in view

    @Test func monthWithTheMostDaysInViewNamesIt() {
        let rows = ScheduleWideWeek.rows(from: day(10, 1), through: day(12, 1), runsAcrossMonths: true)
        let novemberFirst = rows.firstIndex { $0.contains(day(11, 1)) }!

        // Five weeks from the one holding Nov 1: six October days, then November.
        #expect(
            ScheduleWideWeek.dominantMonth(of: Array(rows[novemberFirst..<novemberFirst + 5])) == day(11, 1))
        // Two weeks back: mostly October.
        #expect(
            ScheduleWideWeek.dominantMonth(of: Array(rows[novemberFirst - 3..<novemberFirst + 2]))
                == day(10, 1))
    }

    @Test func evenlySplitWeeksNameTheEarlierMonth() {
        let rows = ScheduleWideWeek.rows(from: day(11, 1), through: day(12, 1), runsAcrossMonths: false)
        let lastOfNovember = rows.firstIndex { $0.contains(day(11, 30)) }!
        let firstOfDecember = rows.firstIndex { $0.contains(day(12, 1)) }!
        // One November day and five December days, then one November week.
        let split = [rows[lastOfNovember], rows[firstOfDecember]]

        #expect(ScheduleWideWeek.dominantMonth(of: split) == day(12, 1))
        #expect(
            ScheduleWideWeek.dominantMonth(of: [ScheduleWideWeek(days: [day(11, 30), day(12, 1)])])
                == day(11, 1))
    }

    @Test func noWeeksInViewNameNoMonth() {
        #expect(ScheduleWideWeek.dominantMonth(of: []) == nil)
    }

    /// A Mac window's scroll view reaches under the sidebar, wider than the
    /// weeks; a scroll to a week lined up by any point but its leading edge
    /// shifts where clicks land against what is drawn.
    @MainActor
    @Test func scrollsLineUpAWeeksLeadingEdgeAtTheTop() {
        #expect(ScheduleWideMonthScroll.weekAnchor.x == 0)
        #expect(ScheduleWideMonthScroll.weekAnchor.y == 0)
    }

    // MARK: Commands

    @Test(arguments: [
        (ScheduleMonthStep.today, "2026-11-20"),
        (.previous, "2026-10-01"),
        (.next, "2026-12-01"),
    ])
    func commandScrollsToTodayOrTheFirstOfTheMonth(step: ScheduleMonthStep, expected: String) {
        let date = step.scrollDate(from: day(11, 1), today: day(11, 20))

        #expect(date.rawValue == expected)
    }

    @Test func commandScrollsTheRowHoldingItsDayToTheTop() {
        let rows = ScheduleWideWeekRows(months: [day(10, 1), day(11, 1), day(12, 1)], runsAcrossMonths: true)

        let row = rows.row(
            containing: ScheduleMonthStep.next.scrollDate(from: day(11, 1), today: day(11, 20)))

        #expect(row?.days.first == day(11, 30))
        #expect(row?.contains(day(12, 1)) == true)
    }
}
