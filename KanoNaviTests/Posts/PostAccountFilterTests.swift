import Foundation
import KanoNaviComponents
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct PostAccountFilterTests {
    @Test func listsTheArchiveXAccountsThenBilibiliWithLowercaseCounts() {
        let archive = PostArchiveAccounts(x: ["Kano_Example", "Archive_Example"], bilibili: ["316381099"])
        let counts = ["kano_example": 2, "archive_example": 1, "316381099": 1, "agency": 1]

        let accounts = PostAccountFilter.accounts(archive)
        let options = PostAccountFilter.options(accounts: accounts, counts: counts, allCount: 5)

        #expect(options.map(\.code) == [nil, "Kano_Example", "Archive_Example", "316381099"])
        #expect(options.map(\.count) == [5, 2, 1, 1])
        #expect(options[1].label == .verbatim("@Kano_Example"))
        #expect(options.map(\.logo) == [nil, .x, .x, .bilibili])
    }

    @Test func beforeTheMonthIndexLoadsTheFilterOffersOnlyAll() {
        let accounts = PostAccountFilter.accounts(nil)

        #expect(accounts.isEmpty)
        #expect(
            PostAccountFilter.options(accounts: accounts, counts: [:], allCount: nil).map(\.code) == [nil])
    }

    @Test func countsAreUnknownBeforeTheTimelineLoads() {
        let options = PostAccountFilter.options(
            accounts: [PostFilterAccount(code: "a", isBilibili: false)], counts: [:], allCount: nil)

        #expect(options.allSatisfy { $0.count == nil })
    }
}
