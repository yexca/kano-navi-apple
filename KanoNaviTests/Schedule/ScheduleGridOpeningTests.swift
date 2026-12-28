#if os(iOS)
    import KanoNaviCore
    import Observation
    import SwiftUI
    import Testing

    @testable import KanoNavi

    /// Where the phone layout's grid, which a Mac never shows, leaves the month
    /// it opens on or scrolls to.
    @MainActor
    struct ScheduleGridOpeningTests {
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

            for grid in grids {
                #expect(await landed(grid))
            }
            // Having landed, the grid names the month it finds in view.
            try await Task.sleep(for: .milliseconds(300))

            for grid in grids {
                #expect(grid.geometry.monthAtTop == december, "\(grid.height) points tall")
                #expect(grid.model.displayedMonth == december)
            }
        }

        /// The scroll view goes back to the month it opened on when its content
        /// changes height, unless the grid has let go of it.
        @Test(arguments: [2, -3])
        func zoomKeepsTheMonthScrolledToAndTodayComesBack(offset: Int) async throws {
            let actions = ScheduleGridActions()
            let grid = try grid(at: .compact, height: 640, actions: actions)
            defer { grid.hosted.close() }
            #expect(await landed(grid))
            let month = december.addingMonths(offset)

            grid.model.showMonth(offset: offset)
            #expect(await Eventually.wait { grid.geometry.hasLanded == false })
            #expect(await landed(grid))
            #expect(grid.geometry.monthAtTop == month)

            actions.zoomRequest = ScheduleZoomRequest(level: .details, serial: 0)
            // The rows settle with a spring.
            try await Task.sleep(for: .milliseconds(800))
            #expect(grid.model.displayedMonth == month)
            #expect(grid.geometry.month(at: 0) == month)

            grid.model.showToday()
            actions.todayTaps += 1
            #expect(await Eventually.wait { grid.geometry.hasLanded == false })
            #expect(await landed(grid))
            #expect(grid.geometry.monthAtTop == december)
            #expect(grid.model.displayedMonth == december)
        }

        /// A level chosen from the menu reaches the grid only once the menu
        /// has closed, which can be after a tap on Today that followed it.
        @Test(arguments: [true, false])
        func todayComesBackWhileTheZoomChanges(todayComesFirst: Bool) async throws {
            let actions = ScheduleGridActions()
            let grid = try grid(at: .compact, height: 640, actions: actions)
            defer { grid.hosted.close() }
            #expect(await landed(grid))
            grid.model.showMonth(offset: -7)
            #expect(await Eventually.wait { grid.geometry.hasLanded == false })
            #expect(await landed(grid))

            let taps = [
                {
                    grid.model.showToday()
                    actions.todayTaps += 1
                },
                { actions.zoomRequest = ScheduleZoomRequest(level: .details, serial: 0) },
            ]
            for tap in todayComesFirst ? taps : taps.reversed() {
                tap()
                try await Task.sleep(for: .milliseconds(30))
            }

            #expect(await Eventually.wait { grid.geometry.hasLanded == false })
            #expect(await landed(grid))
            #expect(grid.geometry.monthAtTop == december)
            #expect(grid.model.displayedMonth == december)
        }

        /// Rows that settle on a level while the grid scrolls to a month have
        /// SwiftUI draw the months it reaches off the main thread, where the
        /// app crashes: the grid does one after the other.
        @Test func zoomWhileTheGridLandsKeepsTheMonth() async throws {
            let heights = stride(from: CGFloat(520), through: 720, by: 40)
            let actions = ScheduleGridActions()
            let grids = try heights.map { try grid(at: .compact, height: $0, actions: actions) }
            defer {
                for grid in grids {
                    grid.hosted.close()
                }
            }
            for grid in grids {
                #expect(await landed(grid))
            }
            let month = december.addingMonths(2)
            for grid in grids { grid.model.showMonth(offset: 2) }
            #expect(await Eventually.wait { grids.allSatisfy { $0.geometry.monthAtTop == month } })

            actions.zoomRequest = ScheduleZoomRequest(level: .details, serial: 0)
            // The rows settle, and the grid goes on to the month.
            try await Task.sleep(for: .milliseconds(1200))

            for grid in grids {
                #expect(await landed(grid))
                #expect(grid.geometry.monthAtTop == month, "\(grid.height) points high")
                #expect(grid.model.displayedMonth == month)
            }
        }

        /// A landing takes about a second, and longer while other tests keep
        /// the main thread busy.
        private func landed(_ grid: Grid) async -> Bool {
            await Eventually.wait(timeout: .seconds(60)) { grid.geometry.hasLanded }
        }

        private struct Grid {
            let height: CGFloat
            let model: ScheduleModel
            let geometry: ScheduleGridGeometry
            let hosted: HostedView
        }

        /// The grid on screen in a window `height` points tall, on 28 December.
        private func grid(
            at level: ScheduleGridLevel, height: CGFloat, actions: ScheduleGridActions = ScheduleGridActions()
        ) throws -> Grid {
            let model = ScheduleModel(
                loader: { ScheduleFixtures.month(containing: $0, events: []) },
                today: { JapanDate(year: 2026, month: 12, day: 28) })
            let geometry = ScheduleGridGeometry()
            let hosted = try HostedView(
                ActedOnGrid(
                    model: model, zoom: ScheduleGridZoom(level: level), geometry: geometry, actions: actions),
                size: CGSize(width: 393, height: height))
            return Grid(height: height, model: model, geometry: geometry, hosted: hosted)
        }
    }

    /// What the screen above the grid passes down for its toolbar's buttons.
    @MainActor
    @Observable
    private final class ScheduleGridActions {
        var todayTaps = 0
        var zoomRequest: ScheduleZoomRequest?
    }

    private struct ActedOnGrid: View {
        let model: ScheduleModel
        let zoom: ScheduleGridZoom
        let geometry: ScheduleGridGeometry
        let actions: ScheduleGridActions

        var body: some View {
            ScheduleGridContent(
                model: model, zoom: zoom, contentLanguage: .en, todayTaps: actions.todayTaps,
                zoomRequest: actions.zoomRequest, geometry: geometry, openDay: { _ in })
        }
    }
#endif
