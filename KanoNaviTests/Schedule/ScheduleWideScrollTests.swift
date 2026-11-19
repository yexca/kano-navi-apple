import KanoNaviCore
import SwiftUI
import Testing

@testable import KanoNavi

/// The wide month grid's rows, the month named as it scrolls, where the
/// commands scroll to, and the sale bars across its days.
struct ScheduleWideScrollTests {
    private func day(_ month: Int, _ day: Int, year: Int = 2026) -> JapanDate {
        JapanDate(year: year, month: month, day: day)
    }

    private func sale(_ id: String, opens: String, closes: String) throws -> ScheduleEvent {
        try ScheduleFixtures.event(
            id: id, startsOn: opens, typeCode: "sale",
            calendarEntries: [
                ["saleMark": "opens", "startsOn": opens, "timePrecision": "date"],
                ["saleMark": "closes", "startsOn": closes, "timePrecision": "date"],
            ])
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

    // MARK: Sale bars

    @Test func salePeriodRunsFromItsOpeningToItsClosingEntry() throws {
        let period = try #require(
            ScheduleSalePeriod(event: try sale("s", opens: "2026-11-03", closes: "2026-11-24")))

        #expect(period.start == day(11, 3))
        #expect(period.end == day(11, 24))
        #expect(period.entryIDs == ["s#0", "s#1"])
    }

    @Test func deadlineAndOrdinaryEntriesAreNoPeriod() throws {
        let deadline = try ScheduleFixtures.event(
            id: "d", startsOn: "2026-11-10", typeCode: "sale",
            calendarEntries: [["saleMark": "closes", "startsOn": "2026-11-10", "timePrecision": "date"]])
        let stream = try ScheduleFixtures.event(id: "e", startsOn: "2026-11-10")

        #expect(ScheduleSalePeriod(event: deadline) == nil)
        #expect(ScheduleSalePeriod(event: stream) == nil)
        #expect(ScheduleSalePeriod(event: try sale("same", opens: "2026-11-10", closes: "2026-11-10")) == nil)
    }

    @Test func barSpansTheColumnsOfItsDaysInEachWeek() throws {
        let period = try #require(
            ScheduleSalePeriod(event: try sale("s", opens: "2026-11-03", closes: "2026-11-24")))
        let rows = ScheduleWideWeek.rows(from: day(11, 1), through: day(11, 1), runsAcrossMonths: true)
        let bars = rows.map { ScheduleWideBar.bars(of: [period], in: $0.days).first }

        // Weeks of Oct 26, Nov 2, 9, 16, 23 and 30.
        #expect(bars[0] == nil)
        #expect(bars[1]?.columns == 1...6)
        #expect(bars[1]?.continuesBefore == false)
        #expect(bars[1]?.continuesAfter == true)
        #expect(bars[2]?.columns == 0...6)
        #expect(bars[4]?.columns == 0...1)
        #expect(bars[4]?.continuesBefore == true)
        #expect(bars[4]?.continuesAfter == false)
        #expect(bars[5] == nil)
    }

    @Test func overlappingBarsTakeTheLowestFreeLane() throws {
        let long = try #require(
            ScheduleSalePeriod(event: try sale("long", opens: "2026-11-03", closes: "2026-11-24")))
        let short = try #require(
            ScheduleSalePeriod(event: try sale("short", opens: "2026-11-11", closes: "2026-11-15")))
        let later = try #require(
            ScheduleSalePeriod(event: try sale("later", opens: "2026-11-09", closes: "2026-11-10")))
        let week = (9...15).map { Optional(day(11, $0)) }

        let bars = ScheduleWideBar.bars(of: ScheduleSalePeriod.merged([[short, later, long]]), in: week)

        #expect(bars.map(\.id) == ["long", "later", "short"])
        #expect(bars.map(\.lane) == [0, 1, 1])
        #expect(bars.first { $0.id == "short" }?.columns == 2...6)
    }

    @Test func monthsListingTheSamePeriodDrawItOnce() throws {
        let period = try #require(
            ScheduleSalePeriod(event: try sale("s", opens: "2026-10-20", closes: "2026-11-05")))

        #expect(ScheduleSalePeriod.merged([[period], [period]]).count == 1)
    }

    @Test func barsLeaveALineForEntriesOrMore() {
        #expect(ScheduleWideWeekRow.shownLanes(of: [], lineCapacity: 4) == 0)
        #expect(ScheduleWideCellMetrics.lines(entryCount: 3, hiddenBars: 0, capacity: 2) == (1, 2))
        #expect(ScheduleWideCellMetrics.lines(entryCount: 1, hiddenBars: 1, capacity: 3) == (1, 1))
        #expect(ScheduleWideCellMetrics.lines(entryCount: 2, hiddenBars: 0, capacity: 2) == (2, 0))
        #expect(ScheduleWideCellMetrics.lines(entryCount: 0, hiddenBars: 2, capacity: 1) == (0, 2))
    }
}
