import SwiftUI

/// Latest Videos in the wide dashboard: one row of the newest videos, as
/// many as the width holds, headed by how many are from the last seven days,
/// with See All opening the Videos tab.
struct NowVideoShelfSection: View {
    let shelf: NowVideoShelf

    @Environment(AppRouter.self) private var router
    @ScaledMetric(relativeTo: .body) private var tileWidth: CGFloat = 200

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NowSectionHeader(
                title: .Now.latestVideosHeader, count: shelf.recentCount > 0 ? shelf.recentCount : nil,
                countLabel: .Now.profileVideoCount(
                    count: shelf.recentCount, days: NowProfile.Counts.videoWindowDays),
                seeAll: openVideos)
            WorksShelfRow(items: shelf.cards, minimumTileWidth: tileWidth) { card in
                VideoTimelineItem(card: card, showsPlatform: false)
            }
        }
        // Only the pictures at the top are worth holding the first frame for.
        .environment(\.mediaImageDecodesCachedFilesAtOnce, false)
    }

    private func openVideos() {
        router.selectedTab = .videos
    }
}
