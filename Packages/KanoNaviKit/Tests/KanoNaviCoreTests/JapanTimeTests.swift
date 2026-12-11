import Foundation
import Testing

@testable import KanoNaviCore

struct JapanTimeTests {
    @Test func dateUsesTokyoAroundMidnight() throws {
        let before = try #require(KanoNaviDateCoding.date(from: "2026-11-09T14:59:59Z"))
        let after = try #require(KanoNaviDateCoding.date(from: "2026-11-09T15:00:00Z"))
        #expect(JapanDate.date(from: before).rawValue == "2026-11-09")
        #expect(JapanDate.date(from: after).rawValue == "2026-11-10")
    }

    #if os(macOS)
        /// The test above passes by chance on a host whose zone is Japan's, so
        /// this runs it in a process whose zone is west or east of Japan: the
        /// first instant of a Japan day is still the day before in Honolulu,
        /// and its last instant already the day after in Kiritimati.
        @Test(arguments: ["Pacific/Honolulu", "Pacific/Kiritimati"])
        func dateUsesTokyoWhateverTheDeviceZone(zone: String) async {
            await #expect(processExitsWith: .success) { [zone] in
                setenv("TZ", zone, 1)
                NSTimeZone.resetSystemTimeZone()
                try #require(TimeZone.current.identifier == zone)
                let before = try #require(KanoNaviDateCoding.date(from: "2026-11-09T14:59:59Z"))
                let after = try #require(KanoNaviDateCoding.date(from: "2026-11-09T15:00:00Z"))
                #expect(JapanDate.date(from: before).rawValue == "2026-11-09")
                #expect(JapanDate.date(from: after).rawValue == "2026-11-10")
            }
        }
    #endif

    @Test(arguments: [
        "2026-02-29", "2026-02-30", "2026-04-31", "1900-02-29", "2026-13-01", "2026-00-10", "2026-11-00",
    ])
    func impossibleDayIsNotAJapanDate(raw: String) {
        #expect(JapanDate(rawValue: raw) == nil)
    }

    @Test(arguments: [
        "2026-1-05", "2026-+1-05", "26-11-05", "2026/11/05", "2026-11-05 ", "abcd-11-05", "0000-01-01", "",
    ])
    func malformedTextIsNotAJapanDate(raw: String) {
        #expect(JapanDate(rawValue: raw) == nil)
    }

    @Test(arguments: ["2024-02-29", "2000-02-29", "2026-12-31", "0001-01-01"])
    func leapDayAndMonthEndsAreJapanDates(raw: String) throws {
        let date = try #require(JapanDate(rawValue: raw))
        #expect(JapanDate(year: date.year, month: date.month, day: date.day) == date)
    }

    @Test func partsMakeACanonicalDate() {
        let date = JapanDate(year: 987, month: 3, day: 4)
        #expect(date.rawValue == "0987-03-04")
        #expect(date.year == 987)
        #expect(date.month == 3)
        #expect(date.day == 4)
    }

    @Test func monthGridStartsMondayAndHasSixWeeks() throws {
        let date = try #require(JapanDate(rawValue: "2026-11-01"))
        #expect(date.monthGrid.count == 42)
        #expect(date.monthGrid.first?.rawValue == "2026-10-26")
        #expect(date.monthGrid.last?.rawValue == "2026-12-06")
    }
}
