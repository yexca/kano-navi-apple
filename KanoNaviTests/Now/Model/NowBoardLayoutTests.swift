import CoreGraphics
import Testing

@testable import KanoNavi

/// The Now tab shows its dashboard only in a wide layout with room for the
/// spotlight and Coming Up side by side, and centres it in a wider window.
struct NowBoardLayoutTests {
    @Test(arguments: [
        (ScreenLayout.compact, CGFloat(2000), NowBoardLayout.oneColumn),
        (.wide, 799, .oneColumn),
        (.wide, 800, .dashboard),
        (.wide, 1400, .dashboard),
    ])
    func dashboardNeedsAWideLayoutWithRoomForIt(
        layout: ScreenLayout, width: CGFloat, expected: NowBoardLayout
    ) {
        #expect(
            NowBoardLayout.forWindow(layout, width: width, dashboardMinimumWidth: 800) == expected)
    }

    @Test(arguments: [
        (CGFloat(1000), CGFloat(0)),
        (1160, 0),
        (1400, 120),
        (1401, 120),
    ])
    func widerWindowCentresTheDashboard(width: CGFloat, expected: CGFloat) {
        #expect(NowBoardLayout.centeringPadding(width: width, maximumWidth: 1160) == expected)
    }

    @Test(arguments: [
        (CGFloat(800), CGFloat(108)),
        (1000, 130),
        (2400, 200),
    ])
    func bannerGrowsWithThePageWithinItsLimits(width: CGFloat, expected: CGFloat) {
        #expect(NowBoardLayout.bannerHeight(width: width) == expected)
    }
}
