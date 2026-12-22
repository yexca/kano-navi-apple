import KanoNaviCore
import SwiftUI

/// The tracks of a release in a wide window, beside its picked edition's
/// details, where to listen and, for a release without editions, the disc
/// photos.
struct WorksReleaseColumns: View {
    let release: WorksRelease
    let album: WorksReleaseAlbum
    /// The width the columns share.
    let width: CGFloat
    let open: (WorksImage) -> Void

    @ContentLocaleSetting private var contentLocale
    /// The column beside the tracks, wide enough for two store buttons in a
    /// row (`WorksStoreGrid`).
    @ScaledMetric(relativeTo: .body) private var sideWidth: CGFloat = 360
    /// The narrowest the tracks get beside that column.
    @ScaledMetric(relativeTo: .body) private var minimumTrackWidth: CGFloat = 400

    var body: some View {
        let isSideBySide = width >= sideWidth + minimumTrackWidth + 24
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
        WorksDetailCard(title: Text(.Works.trackCount(album.tracks.count)), subtitle: editionName) {
            if album.tracks.isEmpty {
                Text(.Works.tracksEmpty)
                    .foregroundStyle(.secondary)
            } else {
                WorksTrackStack(tracks: album.tracks)
                    .padding(.vertical, -10)
            }
        }
    }

    /// The edition whose tracks these are, when there are others to pick.
    private var editionName: Text? {
        guard release.editions.count > 1 else { return nil }
        return album.edition?.edition.name?.resolved(for: contentLocale).map { Text(verbatim: $0.text) }
    }

    private var hasSideContent: Bool {
        album.details.isEmpty == false || WorksStoreGrid.hasLinks(release.stores) || showsDiscPhotos
    }

    /// An edition's card holds the disc photos.
    private var showsDiscPhotos: Bool {
        album.edition == nil && album.discPhotos.isEmpty == false
    }

    private var side: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let edition = album.edition, album.details.isEmpty == false {
                WorksEditionCard(
                    summary: edition, details: album.details, discPhotos: album.discPhotos,
                    releaseTitle: release.title, open: open)
            }
            if WorksStoreGrid.hasLinks(release.stores) {
                WorksDetailCard(title: Text(.Works.stores)) {
                    WorksStoreGrid(listings: release.stores)
                }
            }
            if showsDiscPhotos {
                WorksDetailCard(title: Text(.Works.discPhotos)) {
                    WorksImageStrip(
                        images: album.discPhotos, fallbackTitle: String(localized: .Works.discPhotos),
                        open: open)
                }
            }
        }
    }
}
