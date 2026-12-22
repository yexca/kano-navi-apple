#if os(macOS)
    import KanoNaviCore
    import SwiftUI
    import Testing

    @testable import KanoNavi

    @MainActor
    struct MonthGridCellButtonTests {
        /// VoiceOver on a Mac presses the button's accessibility element
        /// instead of clicking where it is drawn.
        @Test func anAccessibilityPressChoosesTheMonth() async throws {
            let month = try #require(ArchiveMonthKey(rawValue: "2025-02"))
            var choice: MonthPickerChoice?
            let view = try HostedView(
                MonthGridCellButton(
                    cell: MonthGridCell(month: month, count: 45, isEnabled: true), isSelected: false,
                    unit: .posts,
                    choice: Binding {
                        choice
                    } set: {
                        choice = $0
                    }),
                size: CGSize(width: 80, height: 60))
            defer { view.close() }

            try #require(await view.press(identifier: "month.2025-02"))
            #expect(choice == MonthPickerChoice(month: month))
        }
    }
#endif
