import KanoNaviCore
import SwiftUI
import Testing

@testable import KanoNavi

/// Which week the wide month grid keeps at its top while its lazy stack moves
/// by itself, as logged on an iPad and on a Mac.
struct ScheduleWideLandingTests {
    private let start = ContinuousClock.now
    private let december = Self.week(12, 1)
    private let november = Self.week(11, 1)
    private let september = Self.week(9, 1)

    private static func week(_ month: Int, _ day: Int) -> JapanDate {
        JapanDate(year: 2026, month: month, day: day)
    }

    /// The five weeks in view with `first` at the top.
    private func weeks(from first: JapanDate) -> [JapanDate] {
        (0..<5).map { first.addingDays($0 * 7) }
    }

    /// A grid at rest on December's first week, long after it opened.
    private func gridOnDecember() -> ScheduleWideLanding {
        var landing = ScheduleWideLanding()
        landing.begin(december, isAnimated: false, at: start - .seconds(60))
        _ = landing.see(weeks(from: december), lastWeek: nil, at: start - .seconds(60))
        return landing
    }

    // MARK: Scrolls to a week

    /// Previous Month from December: the grid showed September on the way,
    /// which has no notice above it, so the weeks changed height too.
    @Test func stepReachesItsMonthThoughTheGridJumpsAndChangesHeight() {
        var landing = gridOnDecember()
        let step = landing.begin(november, isAnimated: true, at: start)

        #expect(landing.see([], lastWeek: nil, at: start) == .wait)
        #expect(landing.see(weeks(from: september), lastWeek: nil, at: start) == .wait)
        #expect(landing.changeHeight(at: start) == november)
        #expect(landing.see(weeks(from: september), lastWeek: nil, at: start) == .scroll(to: november))
        #expect(landing.see(weeks(from: november), lastWeek: nil, at: start) == .name(weeks(from: november)))
        #expect(landing.end(step, lastWeek: nil, at: start) == .wait)
        #expect(landing.topWeek == november)
    }

    @Test func animatedScrollThatEndsElsewhereIsMadeAgain() {
        var landing = gridOnDecember()
        let step = landing.begin(november, isAnimated: true, at: start)

        #expect(landing.see(weeks(from: september), lastWeek: nil, at: start) == .wait)
        #expect(landing.end(step, lastWeek: nil, at: start) == .scroll(to: november))
        #expect(landing.see(weeks(from: november), lastWeek: nil, at: start) == .name(weeks(from: november)))
    }

    /// The grid shows the destination for a moment, then the weeks it starts
    /// from, before the animation.
    @Test func weeksPassedOnTheWayNameNoMonth() {
        var landing = gridOnDecember()
        let step = landing.begin(november, isAnimated: true, at: start)

        for first in [november, december, Self.week(11, 16), november] {
            #expect(landing.see(weeks(from: first), lastWeek: nil, at: start) == .wait)
        }
        #expect(landing.end(step, lastWeek: nil, at: start) == .name(weeks(from: november)))
    }

    @Test func endOfAnEarlierScrollLeavesTheLatestUnderWay() {
        var landing = gridOnDecember()
        let first = landing.begin(november, isAnimated: true, at: start)
        landing.begin(september, isAnimated: true, at: start)

        #expect(landing.end(first, lastWeek: nil, at: start) == .wait)
        #expect(landing.see(weeks(from: november), lastWeek: nil, at: start) == .wait)
        #expect(landing.topWeek == september)
    }

    @Test func lastWeeksOnlyHaveToComeIntoView() {
        var landing = gridOnDecember()
        let inView = weeks(from: september)
        landing.begin(inView[2], isAnimated: false, at: start)

        #expect(landing.see(inView, lastWeek: inView[4], at: start) == .name(inView))
    }

    @Test func weekThatNeverArrivesIsGivenUp() {
        var landing = gridOnDecember()
        landing.begin(november, isAnimated: false, at: start)

        for _ in 0..<ScheduleWideLanding.maximumRetries {
            #expect(landing.see(weeks(from: september), lastWeek: nil, at: start) == .scroll(to: november))
        }
        #expect(
            landing.see(weeks(from: september), lastWeek: nil, at: start) == .name(weeks(from: september)))
        #expect(landing.topWeek == september)
    }

    // MARK: A grid that moves by itself

    /// A resized Mac window: the week was in place, then the grid jumped.
    @Test func changedHeightKeepsTheWeekThroughALaterJump() {
        var landing = gridOnDecember()

        #expect(landing.changeHeight(at: start) == december)
        #expect(landing.see(weeks(from: december), lastWeek: nil, at: start) == .name(weeks(from: december)))
        let later = start + .milliseconds(400)
        #expect(landing.see(weeks(from: september), lastWeek: nil, at: later) == .scroll(to: december))
        #expect(landing.see(weeks(from: december), lastWeek: nil, at: later) == .name(weeks(from: december)))
    }

    @Test func gridAtRestThatLosesItsWeeksGoesBackToThem() {
        var landing = gridOnDecember()

        #expect(landing.see([], lastWeek: nil, at: start) == .scroll(to: december))
        #expect(landing.see(weeks(from: september), lastWeek: nil, at: start) == .scroll(to: december))
    }

    // MARK: Someone scrolling

    /// A finger or a wheel, and an animation the grid did not start, such as
    /// VoiceOver's.
    @Test(arguments: [ScrollPhase.interacting, .animating])
    func scrollingByHandMovesTheTopWeek(phase: ScrollPhase) {
        var landing = gridOnDecember()

        #expect(landing.enter(phase, at: start) == .wait)
        #expect(landing.see(weeks(from: november), lastWeek: nil, at: start) == .name(weeks(from: november)))
        #expect(landing.enter(.idle, at: start) == .wait)
        #expect(
            landing.see(weeks(from: september), lastWeek: nil, at: start) == .name(weeks(from: september)))
        #expect(landing.topWeek == september)
    }

    @Test func draggingGivesUpTheScrollUnderWay() {
        var landing = gridOnDecember()
        let step = landing.begin(september, isAnimated: true, at: start)
        _ = landing.see(weeks(from: november), lastWeek: nil, at: start)

        #expect(landing.enter(.interacting, at: start) == .name(weeks(from: november)))
        #expect(landing.end(step, lastWeek: nil, at: start) == .wait)
        #expect(landing.topWeek == november)
    }

    /// The phase of the grid's own animation can arrive once a change of
    /// height has already ended it.
    @Test func ownAnimationIsNotAScrollByHand() {
        var landing = gridOnDecember()
        landing.begin(november, isAnimated: true, at: start)
        _ = landing.changeHeight(at: start)

        #expect(landing.enter(.animating, at: start) == .wait)
        #expect(landing.see(weeks(from: september), lastWeek: nil, at: start) == .scroll(to: november))
    }

    /// A notice that comes or goes while someone drags must not pull the
    /// grid back under the finger.
    @Test func changedHeightWhileDraggingOnlyKeepsTheWeekInView() {
        var landing = gridOnDecember()
        _ = landing.enter(.interacting, at: start)
        let dragged = weeks(from: december.addingDays(-7))

        #expect(landing.changeHeight(at: start) == december)
        #expect(landing.see(dragged, lastWeek: nil, at: start) == .name(dragged))
    }

    @Test func gridThatShowedNoWeekKeepsNone() {
        var landing = ScheduleWideLanding()

        #expect(landing.changeHeight(at: start) == nil)
        #expect(landing.see([], lastWeek: nil, at: start) == .wait)
    }
}
