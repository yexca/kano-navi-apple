import Testing

@testable import KanoNavi

/// When the wide month grid replaces its lazy stack.
struct ScheduleWideStackRenewalTests {
    private let start = ContinuousClock.now

    @Test func changeOnItsOwnReplacesTheStackAtOnce() {
        var renewal = ScheduleWideStackRenewal()
        let stack = renewal.stack

        renewal.changeHeight(at: start)
        #expect(renewal.stack == stack + 1)
        #expect(renewal.finishRun() == false)

        renewal.changeHeight(at: start + ScheduleWideStackRenewal.restingTime)
        #expect(renewal.stack == stack + 2)
        #expect(renewal.finishRun() == false)
    }

    /// Dragging a window's edge: each step on a new stack would make it
    /// stutter.
    @Test func runOfChangesReplacesTheStackOnceMoreWhenItIsOver() {
        var renewal = ScheduleWideStackRenewal()
        renewal.changeHeight(at: start)
        let stack = renewal.stack

        for step in 1...20 {
            renewal.changeHeight(at: start + .milliseconds(step * 16))
        }

        #expect(renewal.stack == stack)
        #expect(renewal.finishRun() == true)
        #expect(renewal.stack == stack + 1)
        #expect(renewal.finishRun() == false)
    }
}
