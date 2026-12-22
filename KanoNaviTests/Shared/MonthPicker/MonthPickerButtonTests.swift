#if os(macOS)
    import KanoNaviCore
    import SwiftUI
    import Testing

    @testable import KanoNavi

    @MainActor
    struct MonthPickerButtonTests {
        /// The grid is a popover on a Mac, and the month applies once it has
        /// closed, without another click.
        @Test func aMonthChosenInThePopoverApplies() async throws {
            let month = try #require(ArchiveMonthKey(rawValue: "2026-10"))
            let index = ArchiveMonthIndex(
                months: [ArchiveMonth(month: month.rawValue, total: 5, counts: [:])], isFromCache: false,
                fetchedAt: ArchiveFixtures.fetchedAt)
            var selection: ArchiveMonthKey?
            let view = try HostedView(
                MonthPickerButton(
                    index: index,
                    selection: Binding {
                        selection
                    } set: {
                        selection = $0
                    }, unit: .videos
                )
                .accessibilityIdentifier("picker"),
                size: CGSize(width: 200, height: 100))
            defer { view.close() }

            try #require(await view.press(identifier: "picker"))
            try #require(await view.press(identifier: "month.2026-10"))
            for _ in 0..<150 where selection == nil {
                try await Task.sleep(for: .milliseconds(20))
            }
            #expect(selection == month)
        }
    }
#endif
