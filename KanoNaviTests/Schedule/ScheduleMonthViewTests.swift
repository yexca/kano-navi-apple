import KanoNaviCore
import SwiftUI
import Testing

@testable import KanoNavi

/// When a month redraws: List's paging actions go with the month on screen,
/// which a swipe brings on screen otherwise unchanged.
@MainActor
struct ScheduleMonthViewTests {
    private let november = JapanDate(year: 2026, month: 11, day: 1)
    private let today = JapanDate(year: 2026, month: 11, day: 10)

    /// The List month `november`, as the pager draws it: with `page` on
    /// screen, without it as a neighbour.
    private func listMonth(page: ((Int) -> Void)?) -> ScheduleMonthView {
        ScheduleMonthView(
            month: november, today: today, days: nil, notice: nil, zoom: nil, showsLabel: false,
            selectedDate: today, contentLanguage: .system, action: { _ in }, page: page, retry: {})
    }

    @Test func monthPagedOnScreenRedrawsWithThePagingActions() {
        let neighbour = listMonth(page: nil)
        let onScreen = listMonth(page: { _ in })

        #expect(neighbour != onScreen)
        #expect(onScreen != neighbour)
        // Another paging action of the month on screen draws the same.
        #expect(onScreen == listMonth(page: { _ in }))
    }
}
