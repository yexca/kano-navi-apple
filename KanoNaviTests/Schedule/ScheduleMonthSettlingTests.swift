import Testing

@testable import KanoNavi

/// Every swipe on the List mode's month pages, also one that starts before
/// the month before it has settled, and none pages twice.
struct ScheduleMonthSettlingTests {
    @Test func pageEndsWithItsSpring() {
        var settling = ScheduleMonthSettling()
        let page = settling.begin(1)

        #expect(settling.end(page) == 1)
        #expect(settling.end(page) == nil)
        #expect(settling.end() == nil)
    }

    @Test func quickSwipesEachPageOnce() {
        var settling = ScheduleMonthSettling()
        var months = 0
        var pages: [Int] = []
        for direction in [1, 1, 1, -1] {
            // The drag catches the page before, whose spring still runs.
            months += settling.end() ?? 0
            pages.append(settling.begin(direction))
        }
        // The springs end later, in the order they started.
        for page in pages {
            months += settling.end(page) ?? 0
        }

        #expect(months == 2)
    }

    @Test func caughtPageDoesNotEndTheDragThatCaughtIt() {
        var settling = ScheduleMonthSettling()
        let caught = settling.begin(1)

        #expect(settling.end() == 1)
        #expect(settling.end(caught) == nil)
    }
}
