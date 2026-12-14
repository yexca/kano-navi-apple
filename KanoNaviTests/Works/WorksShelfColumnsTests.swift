import CoreGraphics
import Testing

@testable import KanoNavi

/// How many tiles a shelf row shows for its width.
struct WorksShelfColumnsTests {
    @Test(arguments: [
        // Exactly five 150-point tiles with four 16-point gaps.
        (CGFloat(814), 5),
        // One point short of five.
        (CGFloat(813), 4),
        (CGFloat(1_200), 7),
    ])
    func countsTheTilesThatFit(width: CGFloat, expected: Int) {
        #expect(WorksShelfColumns.count(width: width, minimumTileWidth: 150, spacing: 16) == expected)
    }

    @Test(arguments: [CGFloat(0), 40, 149])
    func aNarrowShelfStillShowsOneTile(width: CGFloat) {
        #expect(WorksShelfColumns.count(width: width, minimumTileWidth: 150, spacing: 16) == 1)
    }
}
