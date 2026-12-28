#if os(macOS)
    import KanoNaviCore
    import SwiftUI
    import Testing

    @testable import KanoNavi

    /// Where the wide month grid leaves its top week when its window changes
    /// height.
    @MainActor
    struct ScheduleWideResizeTests {
        private let locale = Locale(identifier: "en_US")
        /// The first day of the week that opens November 2026.
        private let monday = JapanDate(year: 2026, month: 10, day: 26)

        /// A zoomed window, one with a notice come above the grid, and one
        /// dragged by its edge. The lazy stack's old heights left the week up
        /// to half its height off, for good.
        @Test(arguments: [
            [900, 640], [640, 900], [700, 660], Array(stride(from: 900, through: 640, by: -10)),
        ])
        func topWeekStaysAtTheTop(heights: [CGFloat]) async throws {
            let loader = StubMonthLoader([:])
            let model = ScheduleModel(
                loader: { try await loader.load($0) }, today: { ScheduleFixtures.today })
            let hosted = try HostedView(
                ScheduleWideMonthScroll(model: model, contentLanguage: .en, scrollRequest: nil) { _ in }
                    .environment(\.locale, locale),
                size: CGSize(width: 1000, height: heights[0]))
            defer { hosted.close() }
            let title = monday.accessibilityTitle(locale: locale)
            #expect(try await Eventually.wait { try hosted.offsetInScrollView(ofElementLabeled: title) == 0 })

            for height in heights.dropFirst() {
                hosted.resize(to: CGSize(width: 1000, height: height))
                try await Task.sleep(for: .milliseconds(16))
            }
            // The grid may still move by itself for a while.
            try await Task.sleep(for: ScheduleWideLanding.settlingTime + .milliseconds(300))

            #expect(try hosted.offsetInScrollView(ofElementLabeled: title) == 0)
            #expect(model.displayedMonth == JapanDate(year: 2026, month: 11, day: 1))
        }
    }
#endif
