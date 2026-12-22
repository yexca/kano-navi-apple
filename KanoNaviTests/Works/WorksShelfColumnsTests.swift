import CoreGraphics
import Testing

@testable import KanoNavi

/// How many tiles a shelf row shows for its width, and how a few tiles
/// share their rows.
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

    @Test(arguments: [
        // All in one row, whose tiles take the empty columns' width.
        (2, 3, 2), (3, 3, 3),
        // Three and two; two and two rather than three and one.
        (5, 4, 3), (4, 3, 2),
        (7, 3, 3), (4, 1, 1), (0, 3, 1),
    ])
    func spreadsTilesEvenlyOverRows(tiles: Int, most: Int, expected: Int) {
        #expect(WorksShelfColumns.evenCount(tiles: tiles, most: most) == expected)
    }

    @Test(arguments: [CGFloat(0), 40, 149])
    func aNarrowShelfStillShowsOneTile(width: CGFloat) {
        #expect(WorksShelfColumns.count(width: width, minimumTileWidth: 150, spacing: 16) == 1)
    }
}
