import CoreGraphics
import Testing

@testable import KanoNavi

/// A vertical drag on the List mode's month pages as in Calendar: past a
/// third of the month, or flicked, it pages; otherwise it springs back.
struct ScheduleMonthSwipeTests {
    private let height: CGFloat = 300

    @Test(arguments: [
        // Slow drags past a third of the month page; short ones spring back.
        (-110.0, -115.0, 1), (110.0, 112.0, -1), (-60.0, -70.0, 0), (60.0, 70.0, 0),
        // Flicks page from a short distance.
        (-30.0, -260.0, 1), (25.0, 240.0, -1),
        // A drag pulled back against itself before release springs back.
        (-150.0, 40.0, 0), (150.0, -30.0, 0),
    ])
    func dragPagesPastAThirdOrWhenFlicked(_ translation: Double, _ predicted: Double, _ offset: Int) {
        #expect(
            ScheduleMonthSwipe.offset(translation: translation, predicted: predicted, height: height)
                == offset)
    }

    @Test func thresholdFollowsTheMonthsHeight() {
        #expect(ScheduleMonthSwipe.offset(translation: -90, predicted: -90, height: 240) == 1)
        #expect(ScheduleMonthSwipe.offset(translation: -90, predicted: -90, height: 360) == 0)
    }

    @Test func settlesByTheMonthsHeightOrThePreviousMonths() {
        #expect(ScheduleMonthSwipe.settledOffset(direction: 1, height: 300, previousHeight: 250) == -300)
        #expect(ScheduleMonthSwipe.settledOffset(direction: -1, height: 300, previousHeight: 250) == 250)
        #expect(ScheduleMonthSwipe.settledOffset(direction: 0, height: 300, previousHeight: 250) == 0)
    }

    @Test(arguments: [
        (-99.0, 0), (-100.0, 1), (-180.0, 1), (99.0, 0), (100.0, -1), (40.0, 0), (0.0, 0),
    ])
    func headerNamesTheNextMonthOnceTheDragPassesAThird(_ translation: Double, _ preview: Int) {
        #expect(ScheduleMonthSwipe.preview(translation: translation, height: height) == preview)
    }

    @Test func headerSwitchesBackWhenTheDragReturnsUnderTheThreshold() {
        let path: [CGFloat] = [-20, -80, -120, -150, -90, -30, 40, 110]
        let previews = path.map { ScheduleMonthSwipe.preview(translation: $0, height: height) }

        #expect(previews == [0, 0, 1, 1, 0, 0, 0, -1])
    }

    @Test func settlingCarriesTheFingersSpeed() {
        #expect(ScheduleMonthSwipe.relativeVelocity(-600, from: -100, to: -300) == 3)
        #expect(ScheduleMonthSwipe.relativeVelocity(200, from: 50, to: 0) == -4)
        #expect(ScheduleMonthSwipe.relativeVelocity(-5000, from: -299, to: -300) == 0)
        #expect(ScheduleMonthSwipe.relativeVelocity(-90_000, from: 0, to: -300) == 30)
    }

    @Test(arguments: [(-40.0, -40.0), (180.0, 180.0), (-380.0, -300.0), (300.0, 250.0)])
    func dragStopsWhereANeighbourFillsTheArea(_ offset: CGFloat, _ clamped: CGFloat) {
        #expect(ScheduleMonthSwipe.clampedOffset(offset, height: 300, previousHeight: 250) == clamped)
    }

    /// A drag that catches the months while they settle makes the month they
    /// settle on the month on screen; no month may jump as it does.
    @Test(arguments: [
        // The next month sits a month's height below, the previous one its
        // own height above.
        (1, -120.0, 180.0), (-1, 90.0, -160.0), (0, 35.0, 35.0),
    ])
    func caughtMonthStaysWhereItIsDrawn(_ direction: Int, _ drawn: CGFloat, _ caught: CGFloat) {
        let target = ScheduleMonthSwipe.settledOffset(
            direction: direction, height: height, previousHeight: 250)

        #expect(ScheduleMonthSwipe.caughtOffset(drawn: drawn, target: target) == caught)
    }
}
