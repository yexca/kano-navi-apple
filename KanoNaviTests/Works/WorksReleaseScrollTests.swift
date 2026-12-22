import KanoNaviCore
import SwiftUI
import Testing

@testable import KanoNavi

/// How the album page of a release scrolls.
@MainActor
struct WorksReleaseScrollTests {
    /// A page that changes height while it scrolls moves against the scroll:
    /// with lazy grids inside its cards, each scroll up into a card whose
    /// height had only been estimated was taken back, and the page stuck.
    ///
    /// Whether an estimate is off depends on where the cards start, so this
    /// scrolls a short and a long track list.
    @Test(arguments: [10, 24]) func theHeightStaysTheSameWhileScrolling(trackCount: Int) async throws {
        let long = String(repeating: "A package with a long description that wraps. ", count: 6)
        let tracks = (1...trackCount).map { WorksFixtures.track(no: $0) }
        let release = try WorksFixtures.release(
            id: "r", date: "2020-03-04", covers: [WorksFixtures.image("front.jpg")], tracks: tracks,
            editions: (1...5).map { number in
                WorksFixtures.edition(
                    name: "Edition \(number)", catalog: "EXAM-\(number)", price: "¥3,000", format: "CD",
                    packaging: long, covers: [WorksFixtures.image("front.jpg")], bonuses: ["Booklet"],
                    tracks: tracks)
            },
            storeBonuses: (1...7).map { WorksFixtures.storeBonus("Store \($0)") })
        let hosted = try HostedView(
            WorksReleaseDetail(release: release, notice: nil) {}
                .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
                .environment(\.horizontalSizeClass, .regular),
            size: CGSize(width: 950, height: 600))
        defer { hosted.close() }
        #expect(await Eventually.wait { hosted.scrollHeight != nil })
        // Lets the page lay itself out for the width it has measured.
        try await Task.sleep(for: .milliseconds(200))
        let height = try #require(hosted.scrollHeight)

        var heights: Set<CGFloat> = []
        let offsets = Array(stride(from: 0, through: height - 600, by: 150))
        for offset in offsets + offsets.reversed() {
            hosted.scroll(to: offset)
            try await Task.sleep(for: .milliseconds(20))
            heights.insert(try #require(hosted.scrollHeight))
        }

        #expect(heights == [height])
    }
}
