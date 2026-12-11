import Foundation
import KanoNaviCore
import Testing

/// The widgets word Japan dates as the dates they are in Japan. A Japan day
/// starts at 15:00 UTC the day before, so a style in the device's time zone
/// would name the day before on any device west of Japan.
struct WidgetFormatTests {
    /// A Thursday in Japan, which starts on Wednesday in UTC and in the
    /// Americas.
    private let thursday = JapanDate(year: 2026, month: 11, day: 12)
    private let english = Locale(identifier: "en_US")

    @Test func weekdaysAreTheJapanDates() {
        #expect(WidgetFormat.weekday(thursday, locale: english) == "Thu")
        #expect(WidgetFormat.narrowWeekday(thursday, locale: english) == "T")
        #expect(WidgetFormat.weekday(thursday, locale: Locale(identifier: "ja_JP")) == "木")
    }

    @Test func shortDayIsTheJapanDate() {
        #expect(WidgetFormat.shortDay(thursday, locale: english) == "Thu 12")
    }

    @Test func dayRangeRunsFromTheFirstJapanDateToTheLast() {
        let range = WidgetFormat.dayRange(
            from: thursday, through: thursday.addingDays(6), locale: english)

        #expect(range.replacing("\u{2009}", with: " ") == "Nov 12 – 18")
    }
}
