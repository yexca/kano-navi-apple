import KanoNaviCore
import SwiftUI

/// A personal release in a wide window, laid out like an album page: the
/// banner (`WorksReleaseBanner`), then the tracks beside a column of where
/// to listen, the disc photos and the store bonuses, then a card for each
/// edition. A window too narrow for the column beside the tracks puts it
/// below them.
struct WorksReleaseWideDetail: View {
    let release: WorksRelease
    let facts: [WorksFact]
    let notice: DocumentNotice?
    let reload: () async -> Void
    let open: (WorksImage) -> Void

    /// The column beside the tracks, wide enough for two store buttons in a
    /// row (`WorksStoreGrid`).
    @ScaledMetric(relativeTo: .body) private var sideWidth: CGFloat = 360
    /// The narrowest the tracks get beside that column.
    @ScaledMetric(relativeTo: .body) private var minimumTrackWidth: CGFloat = 400
    @ScaledMetric(relativeTo: .body) private var editionWidth: CGFloat = 340

    @State private var width: CGFloat = 0

    /// Wide enough to read as a page rather than a stretched list.
    private static let maxContentWidth: CGFloat = 1180
    private static let padding: CGFloat = 24

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if let notice {
                    DocumentStatusNotice(notice: notice, reload: reload)
                }
                WorksReleaseBanner(release: release, facts: facts, open: open)
                columns
                editions
            }
            .padding(Self.padding)
            .frame(maxWidth: Self.maxContentWidth)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { newWidth in
                width = newWidth
            }
        }
    }

    @ViewBuilder
    private var columns: some View {
        let isSideBySide = width - Self.padding * 2 >= sideWidth + minimumTrackWidth + 24
        let layout =
            isSideBySide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 28))
        layout {
            tracks
                .frame(maxWidth: .infinity, alignment: .leading)
            if hasSideContent {
                side
                    .frame(width: isSideBySide ? sideWidth : nil)
                    .frame(maxWidth: isSideBySide ? nil : .infinity, alignment: .leading)
            }
        }
    }

    private var tracks: some View {
        WorksDetailCard(title: Text(.Works.trackCount(release.tracks.count))) {
            if release.tracks.isEmpty {
                Text(.Works.tracksEmpty)
                    .foregroundStyle(.secondary)
            } else {
                WorksTrackStack(tracks: release.tracks)
                    .padding(.vertical, -10)
            }
        }
    }

    private var hasSideContent: Bool {
        WorksStoreGrid.hasLinks(release.stores) || discPhotos.isEmpty == false
            || release.storeBonuses.isEmpty == false
    }

    private var discPhotos: [WorksImage] {
        WorksGallery.discPhotos(of: release)
    }

    private var side: some View {
        VStack(alignment: .leading, spacing: 28) {
            if WorksStoreGrid.hasLinks(release.stores) {
                WorksDetailCard(title: Text(.Works.stores)) {
                    WorksStoreGrid(listings: release.stores)
                }
            }
            if discPhotos.isEmpty == false {
                WorksDetailCard(title: Text(.Works.discPhotos)) {
                    WorksImageStrip(
                        images: discPhotos, fallbackTitle: String(localized: .Works.discPhotos), open: open)
                }
            }
            if release.storeBonuses.isEmpty == false {
                WorksDetailCard(
                    title: Text(.Works.storeBonuses),
                    footer: release.editions.isEmpty ? nil : Text(.Works.anyEdition)
                ) {
                    ForEach(release.storeBonuses.enumerated(), id: \.offset) { index, bonus in
                        if index > 0 {
                            Divider()
                        }
                        WorksStoreBonusRow(bonus: bonus, fallbackTitle: release.title, open: open)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var editions: some View {
        let summaries = WorksEditionSummary.summaries(of: release)
        if summaries.isEmpty == false {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: editionWidth), spacing: 24, alignment: .top)],
                alignment: .leading, spacing: 28
            ) {
                ForEach(summaries) { summary in
                    WorksEditionCard(summary: summary, releaseTitle: release.title, open: open)
                }
            }
        }
    }
}
