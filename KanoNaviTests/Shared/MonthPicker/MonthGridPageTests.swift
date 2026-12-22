import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

struct MonthGridPageTests {
    /// A grid of the years 2024 to 2026.
    private static let grid = grid(from: "2024-03")

    private static func grid(from oldest: String) -> MonthGrid {
        MonthGrid(
            index: ArchiveMonthIndex(
                months: [
                    ArchiveMonth(month: oldest, total: 2, counts: [:]),
                    ArchiveMonth(month: "2026-10", total: 5, counts: [:]),
                ], isFromCache: false, fetchedAt: ArchiveFixtures.fetchedAt),
            today: JapanDate(year: 2026, month: 11, day: 15))
    }

    @Test func newestShowsTheNewestYear() throws {
        let page = try #require(MonthGridPage(grid: Self.grid, browsedYear: nil, selection: nil))

        #expect(page.year.year == 2026)
        #expect(page.year.months.count == 12)
        #expect(page.previous == 2025)
        #expect(page.next == nil)
    }

    @Test func aChosenMonthShowsItsYear() throws {
        let march = try #require(ArchiveMonthKey(rawValue: "2024-03"))
        let page = try #require(MonthGridPage(grid: Self.grid, browsedYear: nil, selection: march))

        #expect(page.year.year == 2024)
        #expect(page.previous == nil)
        #expect(page.next == 2025)
    }

    @Test func theBrowsedYearShowsInsteadOfTheChosenMonths() throws {
        let march = try #require(ArchiveMonthKey(rawValue: "2024-03"))
        let page = try #require(MonthGridPage(grid: Self.grid, browsedYear: 2025, selection: march))

        #expect(page.year.year == 2025)
        #expect(page.previous == 2024)
        #expect(page.next == 2026)
    }

    /// Another kind of post has its own index, which may start later.
    @Test(arguments: [(2010, 2025), (2030, 2026)])
    func aYearOutsideTheGridShowsTheNearest(browsed: Int, shown: Int) throws {
        let page = try #require(
            MonthGridPage(grid: Self.grid(from: "2025-06"), browsedYear: browsed, selection: nil))

        #expect(page.year.year == shown)
    }

    @Test func aGridWithoutYearsHasNoPage() {
        let index = ArchiveMonthIndex(months: [], isFromCache: false, fetchedAt: ArchiveFixtures.fetchedAt)
        let empty = MonthGrid(index: index, today: JapanDate(year: 2026, month: 11, day: 15))

        #expect(MonthGridPage(grid: empty, browsedYear: 2025, selection: nil) == nil)
    }
}
