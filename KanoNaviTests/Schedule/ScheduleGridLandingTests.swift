#if os(iOS)
    import KanoNaviCore
    import SwiftUI
    import Testing

    @testable import KanoNavi

    /// Where the phone layout's grid, which a Mac never shows, leaves the month
    /// it opens on.
    @MainActor
    struct ScheduleGridLandingTests {
        private let december = JapanDate(year: 2026, month: 12, day: 1)

        /// December 2026 follows a month of six weeks. The lazy stack takes that
        /// month for one of five until it draws it, which left December a week
        /// lower, under November's last week, at some heights of each level.
        @Test(arguments: [ScheduleGridLevel.compact, .stacked, .details])
        func monthAfterOneOfSixWeeksOpensAtTheTop(level: ScheduleGridLevel) async throws {
            let grids = try stride(from: 520, through: 720, by: 40).map { try grid(at: level, height: $0) }
            defer {
                for grid in grids {
                    grid.hosted.close()
                }
            }

            // The stack may still move the grid by itself for a while.
            try await Task.sleep(for: ScheduleGridContent.landingTime + .milliseconds(300))

            for grid in grids {
                #expect(grid.geometry.monthAtTop == december, "\(grid.height) points tall")
                #expect(grid.model.displayedMonth == december)
            }
        }

        private struct Grid {
            let height: CGFloat
            let model: ScheduleModel
            let geometry: ScheduleGridGeometry
            let hosted: HostedView
        }

        /// The grid on screen in a window `height` points tall, on 28 December.
        private func grid(at level: ScheduleGridLevel, height: CGFloat) throws -> Grid {
            let model = ScheduleModel(
                loader: { ScheduleFixtures.month(containing: $0, events: []) },
                today: { JapanDate(year: 2026, month: 12, day: 28) })
            let geometry = ScheduleGridGeometry()
            let hosted = try HostedView(
                ScheduleGridContent(
                    model: model, zoom: ScheduleGridZoom(level: level), contentLanguage: .en, todayTaps: 0,
                    geometry: geometry, openDay: { _ in }),
                size: CGSize(width: 393, height: height))
            return Grid(height: height, model: model, geometry: geometry, hosted: hosted)
        }
    }
#endif
