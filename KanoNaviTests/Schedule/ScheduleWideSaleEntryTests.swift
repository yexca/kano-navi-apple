import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// A sale in the wide month grid: its opening and closing entries each stand
/// as an entry line on their own day, name their mark and time, and count
/// toward "+n" like any entry, with nothing on the days between.
struct ScheduleWideSaleEntryTests {
    private let november = JapanDate(year: 2026, month: 11, day: 1)
    private let english = Locale(identifier: "en_GB")

    private func day(_ day: Int) -> JapanDate {
        JapanDate(year: 2026, month: 11, day: day)
    }

    /// A sale opening at noon JST on Tuesday, Nov 3 and closing on Tuesday,
    /// Nov 24, three weeks later, without a clock time.
    private func sale() throws -> ScheduleEvent {
        try ScheduleFixtures.event(
            id: "tickets", startsOn: "2026-11-03", startsAt: "2026-11-03T03:00:00Z", typeCode: "sale",
            calendarEntries: [
                [
                    "saleMark": "opens", "startsOn": "2026-11-03", "startsAt": "2026-11-03T03:00:00Z",
                    "timePrecision": "exact",
                ],
                ["saleMark": "closes", "startsOn": "2026-11-24", "timePrecision": "date"],
            ])
    }

    private func row(_ item: ScheduleDayEntry) -> ScheduleDayRowModel {
        ScheduleDayRowModel(item, contentLanguage: .system, locale: english)
    }

    @Test func saleEntriesStandOnTheirOwnDaysWithNothingBetween() throws {
        let days = ScheduleMonthDays(month: november, events: [try sale()])

        #expect(days.entries(on: day(3)).map(\.entry.saleMark) == [.opens])
        #expect(days.entries(on: day(24)).map(\.entry.saleMark) == [.closes])
        #expect(days.entries(on: day(10)).isEmpty)
        #expect(days.datesWithEntries == [day(3), day(24)])
    }

    @Test func openingLineNamesItsMarkAndTime() throws {
        let days = ScheduleMonthDays(month: november, events: [try sale()])
        let row = row(try #require(days.entries(on: day(3)).first))

        #expect(ScheduleWideEntryLine.saleMark(of: row) == .opens)
        #expect(ScheduleWideEntryLine.start(of: row) == "12:00")
        #expect(ScheduleWideEntryLine.summary(of: row, locale: english) == "Opens: tickets, 12:00 JST")
    }

    @Test func closingLineWithoutATimeNamesItsMarkAndAllDay() throws {
        let days = ScheduleMonthDays(month: november, events: [try sale()])
        let row = row(try #require(days.entries(on: day(24)).first))

        #expect(ScheduleWideEntryLine.saleMark(of: row) == .closes)
        #expect(ScheduleWideEntryLine.start(of: row) == nil)
        #expect(ScheduleWideEntryLine.summary(of: row, locale: english) == "Closes: tickets, All Day")
    }

    @Test func ordinaryLineNamesNoMark() throws {
        let stream = try ScheduleFixtures.event(
            id: "karaoke", startsOn: "2026-11-03", startsAt: "2026-11-03T11:00:00Z")
        let days = ScheduleMonthDays(month: november, events: [stream])
        let row = row(try #require(days.entries(on: day(3)).first))

        #expect(ScheduleWideEntryLine.saleMark(of: row) == nil)
        #expect(ScheduleWideEntryLine.summary(of: row, locale: english) == "karaoke, 20:00 JST")
    }

    @Test func saleEntryCountsTowardMoreLikeAnyEntry() throws {
        let streams = try (0..<2).map {
            try ScheduleFixtures.event(id: "stream\($0)", startsOn: "2026-11-03")
        }
        let days = ScheduleMonthDays(month: november, events: [try sale()] + streams)
        let entries = days.entries(on: day(3))

        #expect(entries.count == 3)
        // Two lines fit: one entry, then "+2".
        #expect(ScheduleWideCellMetrics.lines(entryCount: entries.count, capacity: 2) == (1, 2))
        // Three fit: all of them, no "+n".
        #expect(ScheduleWideCellMetrics.lines(entryCount: entries.count, capacity: 3) == (3, 0))
    }

    @Test(arguments: [
        (3, 2, 1, 2),
        (2, 2, 2, 0),
        (0, 1, 0, 0),
        // A cell with room for no line still names its count.
        (4, 0, 0, 4),
    ])
    func moreTakesTheLastLine(entryCount: Int, capacity: Int, shown: Int, more: Int) {
        #expect(ScheduleWideCellMetrics.lines(entryCount: entryCount, capacity: capacity) == (shown, more))
    }
}
