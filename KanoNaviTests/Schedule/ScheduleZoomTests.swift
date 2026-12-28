import CoreGraphics
import KanoNaviCore
import SwiftUI
import Testing

@testable import KanoNavi

/// Resizing the grid's rows: the week under a pinch stays where it was, what
/// days draw changes only at thresholds, and the month in view is read from
/// where the months are.
@MainActor
struct ScheduleZoomTests {
    private func week(_ day: Int) -> ScheduleWeekID {
        ScheduleWeekID(firstDay: JapanDate(year: 2026, month: 11, day: day))
    }

    /// Weeks of `height` stacked from `top`, as the grid lays them out.
    private func weeks(from top: CGFloat, height: CGFloat) -> [(
        id: ScheduleWeekID, top: CGFloat, height: CGFloat
    )] {
        [2, 9, 16, 23].enumerated().map { index, day in
            (week(day), top + CGFloat(index) * height, height)
        }
    }

    /// Where a scroll to the anchored week with `anchor`'s unit point places
    /// the week's top in a scroll view `viewport` tall.
    private func placedTop(of anchor: ScheduleZoomAnchor, rowHeight: CGFloat, viewport: CGFloat) -> CGFloat {
        anchor.unitPoint(rowHeight: rowHeight, viewportHeight: viewport).y * (viewport - rowHeight)
    }

    // MARK: Anchor

    @Test func pinchCentreFindsTheWeekUnderIt() throws {
        let anchor = try #require(ScheduleZoomAnchor.find(at: 300, in: weeks(from: 40, height: 100)))

        #expect(anchor.week == week(16))
        #expect(anchor.fraction == 0.6)
        #expect(anchor.location == 300)
    }

    @Test func pinchBetweenMonthsTakesTheNearestWeek() throws {
        let gap = [(week(2), CGFloat(0), CGFloat(70)), (week(9), CGFloat(130), CGFloat(70))]
        let anchor = try #require(ScheduleZoomAnchor.find(at: 110, in: gap))

        #expect(anchor.week == week(9))
        #expect(anchor.fraction == 0)
        #expect(ScheduleZoomAnchor.find(at: 10, in: []) == nil)
    }

    @Test(arguments: [70.0, 96, 120, 164, 232, 320, 423])
    func anchoredWeekKeepsItsPlaceAsRowsResize(rowHeight: Double) throws {
        let viewport: CGFloat = 680
        let anchor = try #require(ScheduleZoomAnchor.find(at: 290, in: weeks(from: 20, height: 70)))
        let height = CGFloat(rowHeight)
        let top = placedTop(of: anchor, rowHeight: height, viewport: viewport)

        // The point under the pinch's centre is the same point of the week.
        #expect(abs(top + anchor.fraction * height - 290) < 0.001)
    }

    @Test func weekReachingPastTheTopStillKeepsItsPlace() throws {
        let viewport: CGFloat = 680
        let anchor = try #require(ScheduleZoomAnchor.find(at: 60, in: weeks(from: 0, height: 120)))
        let top = placedTop(of: anchor, rowHeight: 320, viewport: viewport)

        #expect(top < 0)
        #expect(abs(top + anchor.fraction * 320 - 60) < 0.001)
    }

    // MARK: Zoom

    @Test func pinchRedrawsDaysOnlyAtThresholds() {
        let zoom = ScheduleGridZoom(level: .compact)
        zoom.beginPinch()

        zoom.stretch(by: 1.1)
        #expect(zoom.rowHeight == 77)
        #expect(zoom.marks == .dots)
        zoom.stretch(by: 1.25)
        #expect(zoom.marks == .bars)
        zoom.stretch(by: 1.7)
        #expect(zoom.marks == .titles(lines: 4))
        #expect(zoom.level == .compact)
        #expect(zoom.isPinching)
    }

    @Test func releaseRestsOnTheLevelItSettlesOn() {
        let zoom = ScheduleGridZoom(level: .details)
        zoom.beginPinch()
        zoom.stretch(by: 1.4)

        let level = zoom.settlingLevel(scaleVelocity: 0)
        zoom.rest(on: level)

        #expect(level == .detailsMore)
        #expect(zoom.rowHeight == ScheduleGridLevel.detailsMore.rowHeight)
        #expect(zoom.marks == .titles(lines: 7))
        #expect(zoom.isPinching == false)
    }

    @Test func accessibilityTextSizesFoldTheZoomToDots() {
        let zoom = ScheduleGridZoom(level: .tall)
        zoom.setFoldsToDots(true)
        #expect(zoom.marks == .dots)
        zoom.setFoldsToDots(false)
        #expect(zoom.marks == .titles(lines: 11))
    }

    // MARK: Month in view

    @Test func monthInViewIsTheFirstReachingBelowTheLine() {
        let geometry = ScheduleGridGeometry()
        geometry.viewportHeight = 680
        let november = JapanDate(year: 2026, month: 11, day: 1)
        let december = JapanDate(year: 2026, month: 12, day: 1)
        geometry.setWeeks(of: november, frame: CGRect(x: 0, y: -800, width: 400, height: 1100))
        geometry.setWeeks(of: december, frame: CGRect(x: 0, y: 340, width: 400, height: 1000))

        // November's last week still reaches below the top third.
        #expect(geometry.month(at: 680 * ScheduleGridGeometry.monthLine) == november)
        // Once it has passed above the line, December is in view.
        geometry.setWeeks(of: november, frame: CGRect(x: 0, y: -1000, width: 400, height: 1100))
        #expect(geometry.month(at: 680 * ScheduleGridGeometry.monthLine) == december)
    }

    /// The lazy stack moved the grid from November to December by itself, and
    /// November did not report that it had left, as logged on an iPhone.
    @Test func monthThatLeftWithoutAReportIsNotInView() {
        let geometry = ScheduleGridGeometry()
        geometry.viewportHeight = 560
        let november = JapanDate(year: 2026, month: 11, day: 1)
        let december = JapanDate(year: 2026, month: 12, day: 1)
        geometry.setMonth(november, isAtTop: true)
        geometry.setWeeks(of: november, frame: CGRect(x: 0, y: 338, width: 400, height: 420))
        #expect(geometry.month(at: 168) == november)
        #expect(geometry.monthAtTop == november)

        geometry.setWeeks(of: december, frame: CGRect(x: 0, y: 38, width: 400, height: 350))

        #expect(geometry.month(at: 168) == december)
        #expect(geometry.monthAtTop == nil)
        #expect(geometry.visibleWeeks().allSatisfy { $0.top < 388 })
        // Scrolled back to where November was last, it is in view again.
        geometry.setWeeks(of: december, frame: CGRect(x: 0, y: 808, width: 400, height: 350))
        #expect(geometry.month(at: 168) == november)
    }

    /// SwiftUI reports only changes, so a month that left the screen and came
    /// back to where it was says no more than that it is there.
    @Test func monthThatComesBackToItsPlaceIsInViewAgain() {
        let geometry = ScheduleGridGeometry()
        geometry.viewportHeight = 560
        let september = JapanDate(year: 2026, month: 9, day: 1)
        let december = JapanDate(year: 2026, month: 12, day: 1)
        geometry.setMonth(december, isAtTop: true)
        geometry.setWeeks(of: december, frame: CGRect(x: 0, y: 38, width: 400, height: 350))
        geometry.hideMonth(december)
        #expect(geometry.month(at: 168) == nil)
        #expect(geometry.monthAtTop == nil)
        geometry.setWeeks(of: september, frame: CGRect(x: 0, y: 60, width: 400, height: 350))
        #expect(geometry.month(at: 168) == september)

        geometry.showMonth(december)
        geometry.hideMonth(september)

        #expect(geometry.month(at: 168) == december)
        #expect(geometry.monthAtTop == december)
    }

    @Test func visibleWeeksAreMeasuredFromTheMonthsWeeks() {
        let geometry = ScheduleGridGeometry()
        geometry.viewportHeight = 680
        // November 2026 has six weeks.
        let november = JapanDate(year: 2026, month: 11, day: 1)
        geometry.setWeeks(of: november, frame: CGRect(x: 0, y: -100, width: 400, height: 6 * 120))

        let weeks = geometry.visibleWeeks().sorted { $0.top < $1.top }

        #expect(weeks.first?.id == ScheduleWeekID(firstDay: november))
        #expect(weeks.first?.top == -100)
        #expect(weeks.map(\.height).allSatisfy { $0 == 120 })
        #expect(weeks.count == 6)
    }
}
