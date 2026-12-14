import KanoNaviCore
import SwiftUI

/// The Works entry in a wide window: the years the collection spans, then a
/// shelf each of the newest own releases, the newest works Kano took part
/// in and the newest uploads, each headed by its area's count and See All,
/// and On This Day as a grid of tiles. Each shelf shows as many covers as
/// the window's width holds.
struct WorksHomeShelves: View {
    let works: WorksResponse
    /// Every upload newest first; empty while neither upload read has a value.
    let uploads: [WorksUploadCard]
    let onThisDay: WorksOnThisDay
    let notice: DocumentNotice?
    let reload: () async -> Void

    @ScaledMetric(relativeTo: .body) private var coverWidth: CGFloat = 150
    @ScaledMetric(relativeTo: .body) private var uploadWidth: CGFloat = 200

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                if let notice {
                    DocumentStatusNotice(notice: notice, reload: reload)
                }

                WorksSummaryHeader(summary: works.summary)

                WorksShelf(
                    title: .Works.areaReleases, count: works.summary.personal, destination: .releases,
                    identifier: "releases", items: Self.newestFirst(works.personal, date: \.date),
                    minimumTileWidth: coverWidth
                ) { release in
                    NavigationLink(value: WorksDestination.release(release.id)) {
                        WorksReleaseCard(release: release)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("works.release." + release.id)
                }

                WorksShelf(
                    title: .Works.areaParticipation, count: works.summary.participation,
                    destination: .participation, identifier: "participation",
                    items: Self.newestFirst(works.participation, date: \.date), minimumTileWidth: coverWidth
                ) { work in
                    NavigationLink(value: WorksDestination.participationWork(work.id)) {
                        WorksParticipationCard(work: work)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("works.participation." + work.id)
                }

                // The heading stays while the upload reads have no value, so
                // See All still opens Uploads, which says why it has nothing.
                WorksShelf(
                    title: .Works.areaUploads, count: works.summary.uploads, destination: .uploads,
                    identifier: "uploads", items: uploads, minimumTileWidth: uploadWidth
                ) { card in
                    WorksUploadWatchButton(card: card) {
                        WorksUploadCardView(card: card)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("works.latestUpload." + card.id)
                }

                if onThisDay.entries.isEmpty == false {
                    WorksOnThisDayGrid(entries: onThisDay.entries)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
    }

    /// `items` newest first, as the full lists show them by default.
    private static func newestFirst<Item>(_ items: [Item], date: (Item) -> JapanDate) -> [Item] {
        WorksYearGroup.groups(of: items, order: .newestFirst, date: date).flatMap(\.items)
    }
}

#Preview {
    let uploads = WorksUploadCard.newestFirst(
        list: WorksPreviewData.uploadList, stored: WorksPreviewData.uploads)
    NavigationStack {
        WorksHomeShelves(
            works: WorksPreviewData.works, uploads: uploads,
            onThisDay: WorksOnThisDay(
                releases: WorksPreviewData.works.personal,
                participation: WorksPreviewData.works.participation,
                uploads: uploads, today: JapanDate(year: 2026, month: 5, day: 5)),
            notice: nil, reload: {})
    }
    .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
    .frame(width: 900, height: 700)
}
