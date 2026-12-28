import KanoNaviCore
import Testing

@testable import KanoNavi

/// How long the phone layout's grid keeps the month it opens on or scrolls to
/// at the top.
struct ScheduleGridLandingTests {
    private let november = JapanDate(year: 2026, month: 11, day: 1)
    private let december = JapanDate(year: 2026, month: 12, day: 1)

    /// The lazy stack moves the grid once more after a scroll, however late:
    /// the month has to stay at the top again for as long as before.
    @Test func gridScrollsAgainUntilTheMonthStaysAtTheTop() {
        var landing = ScheduleGridLanding(month: december)
        #expect(landing.look(monthAtTop: nil) == .scroll)
        for _ in 1..<ScheduleGridLanding.settledLooks {
            #expect(landing.look(monthAtTop: december) == .wait)
        }

        #expect(landing.look(monthAtTop: november) == .scroll)
        for _ in 1..<ScheduleGridLanding.settledLooks {
            #expect(landing.look(monthAtTop: december) == .wait)
        }
        #expect(landing.look(monthAtTop: december) == .end)
    }

    /// Scrolling again while Today's scroll is on its way would make it jump.
    @Test func animatedScrollToTheMonthIsLeftToEnd() {
        var landing = ScheduleGridLanding(month: december, followsScroll: true)
        #expect(landing.look(monthAtTop: november) == .wait)
        for _ in 1..<ScheduleGridLanding.looksForScrollToEnd {
            #expect(landing.look(monthAtTop: nil, isScrolling: true) == .wait)
        }

        #expect(landing.look(monthAtTop: november) == .scroll)
        #expect(landing.look(monthAtTop: december) == .wait)
    }

    /// SwiftUI can report a scroll that never moves the grid nor ends.
    @Test func landingGoesOnWhenTheAnimatedScrollNeverEnds() {
        var landing = ScheduleGridLanding(month: december, followsScroll: true)
        for _ in 0..<ScheduleGridLanding.looksForScrollToEnd {
            #expect(landing.look(monthAtTop: november, isScrolling: true) == .wait)
        }
        #expect(landing.look(monthAtTop: november, isScrolling: true) == .scroll)
    }

    /// SwiftUI reports no scroll where the grid cannot move.
    @Test func landingGoesOnWhenTheAnimatedScrollNeverBegins() {
        var landing = ScheduleGridLanding(month: december, followsScroll: true)
        for _ in 0..<ScheduleGridLanding.looksForScrollToBegin {
            #expect(landing.look(monthAtTop: nil) == .wait)
        }
        #expect(landing.look(monthAtTop: nil) == .scroll)
    }

    /// The last months are too short to reach the top.
    @Test func landingEndsOnAMonthThatCannotReachTheTop() {
        var landing = ScheduleGridLanding(month: december)
        for _ in 1..<ScheduleGridLanding.maximumLooks {
            #expect(landing.look(monthAtTop: nil) == .scroll)
        }
        #expect(landing.look(monthAtTop: nil) == .end)
    }
}
