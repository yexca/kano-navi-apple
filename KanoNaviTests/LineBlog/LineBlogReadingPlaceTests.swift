import KanoNaviCore
import Testing

@testable import KanoNavi

/// Which block a change of languages puts back at the top.
@MainActor struct LineBlogReadingPlaceTests {
    @Test(arguments: [
        ([Int](), Int?.none), ([LineBlogReadingPlace.header, 0, 1], nil), ([4, 2, 3], 2),
        ([LineBlogReadingPlace.footer], LineBlogReadingPlace.footer),
    ])
    func topBlockIsTheFirstOnScreenOnceTheHeaderIsGone(visible: [Int], expected: Int?) {
        let place = LineBlogReadingPlace()
        place.see(visible, in: .both(.en))

        #expect(place.topBlock(beforeChangeTo: .translation(.en)) == expected)
    }

    @Test func blocksReportedInTheNewLayoutDoNotMoveThePlace() {
        let place = LineBlogReadingPlace()
        place.see([2, 3], in: .both(.en))
        place.see([3, 4], in: .translation(.en))

        #expect(place.topBlock(beforeChangeTo: .translation(.en)) == 2)
    }

    @Test func eachChangeStartsFromWhatWasOnScreenLast() {
        let place = LineBlogReadingPlace()
        place.see([2, 3], in: .both(.en))
        #expect(place.topBlock(beforeChangeTo: .translation(.en)) == 2)

        place.see([5, 6], in: .translation(.en))
        #expect(place.topBlock(beforeChangeTo: .original) == 5)
        // The same blocks stay on screen, so nothing is reported.
        #expect(place.topBlock(beforeChangeTo: .both(.en)) == 5)
    }
}
