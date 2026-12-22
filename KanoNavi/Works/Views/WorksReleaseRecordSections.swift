import KanoNaviCore
import SwiftUI

/// The list sections of a release below its header: tracks by disc, disc
/// photos, the editions, store bonuses and where to listen.
struct WorksReleaseRecordSections: View {
    let release: WorksRelease
    let open: (WorksImage) -> Void

    var body: some View {
        WorksReleaseTrackSection(tracks: release.tracks)

        WorksImageSection(
            title: .Works.discPhotos, images: WorksGallery.discPhotos(of: release), open: open)

        WorksEditionSections(release: release, open: open)

        WorksStoreBonusSection(
            bonuses: release.storeBonuses, isForAnyEdition: release.editions.isEmpty == false,
            releaseTitle: release.title, open: open)

        WorksStoreSection(listings: release.stores)
    }
}
