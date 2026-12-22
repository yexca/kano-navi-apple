import CoreGraphics
import Testing

@testable import KanoNavi

/// The Now tab takes two columns only in a wide layout with room for both,
/// and centres them in a wider window.
struct NowBoardLayoutTests {
    @Test(arguments: [
        (ScreenLayout.compact, CGFloat(2000), NowBoardLayout.oneColumn),
        (.wide, 799, .oneColumn),
        (.wide, 800, .dashboard),
        (.wide, 1400, .dashboard),
    ])
    func dashboardNeedsAWideLayoutWithRoomForBothColumns(
        layout: ScreenLayout, width: CGFloat, expected: NowBoardLayout
    ) {
        #expect(
            NowBoardLayout.forWindow(layout, width: width, sideColumnWidth: 360, mainColumnMinimumWidth: 440)
                == expected)
    }

    @Test(arguments: [
        (CGFloat(1000), CGFloat(0)),
        (1160, 0),
        (1400, 120),
        (1401, 120),
    ])
    func widerWindowCentresTheColumns(width: CGFloat, expected: CGFloat) {
        #expect(NowBoardLayout.centeringPadding(width: width, maximumWidth: 1160) == expected)
    }
}
