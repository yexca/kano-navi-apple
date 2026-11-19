import CoreGraphics
import KanoNaviCore
import Testing

@testable import KanoNavi

/// How the wide month grid fits entries in a cell, and where the List
/// mode's entries scroll for a selected day.
struct ScheduleWideLayoutTests {
    @Test(arguments: [
        // A cell 120 tall under a 24 header with 16-point lines.
        (CGFloat(120), CGFloat(24), CGFloat(16), 5),
        (60, 24, 16, 1),
        // Too short for a line still gives one place, for "+n".
        (30, 24, 16, 1),
        // Not measured yet.
        (120, 0, 0, 1),
    ])
    func lineCapacityFitsWholeLines(height: CGFloat, header: CGFloat, line: CGFloat, expected: Int) {
        #expect(
            ScheduleWideCellMetrics.lineCapacity(cellHeight: height, headerHeight: header, lineHeight: line)
                == expected)
    }

    @Test func timesShowOnlyInCellsWideEnough() {
        var metrics = ScheduleWideCellMetrics(minimumTimedWidth: 104)

        metrics.cellSize = CGSize(width: 103, height: 100)
        #expect(metrics.showsTimes == false)

        metrics.cellSize = CGSize(width: 104, height: 100)
        #expect(metrics.showsTimes)
    }

    @Test func unmeasuredCellsShowNoTimes() {
        #expect(ScheduleWideCellMetrics(cellSize: CGSize(width: 400, height: 100)).showsTimes == false)
    }

    @Test func agendaScrollsToTheDayOrTheNextWithEntries() {
        let dates = [3, 7, 24].map { JapanDate(year: 2026, month: 11, day: $0) }

        #expect(ScheduleWideAgenda.scrollTarget(for: dates[1], in: dates) == dates[1])
        #expect(
            ScheduleWideAgenda.scrollTarget(for: JapanDate(year: 2026, month: 11, day: 20), in: dates)
                == dates[2])
        #expect(
            ScheduleWideAgenda.scrollTarget(for: JapanDate(year: 2026, month: 11, day: 30), in: dates)
                == dates[2])
        #expect(ScheduleWideAgenda.scrollTarget(for: JapanDate(year: 2026, month: 11, day: 1), in: []) == nil)
    }

    @Test func monthDaysListTheDaysWithEntriesInOrder() throws {
        let month = JapanDate(year: 2026, month: 11, day: 1)
        let events = try ["2026-11-24", "2026-11-03", "2026-12-01", "2026-11-03"].enumerated().map {
            try ScheduleFixtures.event(id: "e\($0.offset)", startsOn: $0.element)
        }

        let days = ScheduleMonthDays(month: month, events: events)

        #expect(days.datesWithEntries == [3, 24].map { JapanDate(year: 2026, month: 11, day: $0) })
    }
}
