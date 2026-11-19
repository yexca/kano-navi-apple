import KanoNaviCore
import Testing

@testable import KanoNavi

/// The ‹ Today › controls and the View menu's commands page by whole
/// months and come back to today.
@MainActor
struct ScheduleMonthStepTests {
    private let today = ScheduleFixtures.today

    private func model() -> ScheduleModel {
        ScheduleModel(loader: { _ in throw APIError.offline }, today: { ScheduleFixtures.today })
    }

    @Test(arguments: [
        (ScheduleMonthStep.previous, "2026-01-15", "2025-12-01"),
        (.next, "2026-12-15", "2027-01-01"),
        (.next, "2027-01-01", "2027-02-01"),
        (.today, "2030-05-01", "2026-11-01"),
    ])
    func stepTargetsTheMonth(step: ScheduleMonthStep, from raw: String, expected: String) throws {
        let month = try #require(JapanDate(rawValue: raw))

        #expect(step.target(from: month, today: today).rawValue == expected)
    }

    @Test func nextAndPreviousSelectTheFirstDayOrToday() {
        let model = model()

        model.go(.next)

        #expect(model.displayedMonth == JapanDate(year: 2026, month: 12, day: 1))
        #expect(model.selectedDate == JapanDate(year: 2026, month: 12, day: 1))

        model.go(.previous)

        #expect(model.displayedMonth == JapanDate(year: 2026, month: 11, day: 1))
        #expect(model.selectedDate == today)
    }

    @Test func todayComesBackFromAnotherMonth() {
        let model = model()
        model.select(JapanDate(year: 2027, month: 3, day: 9))

        model.go(.today)

        #expect(model.displayedMonth == today.firstOfMonth)
        #expect(model.selectedDate == today)
    }
}
