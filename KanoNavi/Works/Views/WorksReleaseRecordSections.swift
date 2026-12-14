import KanoNaviCore
import SwiftUI

/// The list sections of a release below its header: tracks by disc, disc
/// photos, each edition, store bonuses and where to listen.
struct WorksReleaseRecordSections: View {
    let release: WorksRelease
    let open: (WorksImage) -> Void

    var body: some View {
        WorksReleaseTrackSection(tracks: release.tracks)

        WorksImageSection(
            title: .Works.discPhotos, images: WorksGallery.discPhotos(of: release), open: open)

        ForEach(WorksEditionSummary.summaries(of: release)) { summary in
            WorksEditionSection(summary: summary, releaseTitle: release.title, open: open)
        }

        WorksStoreBonusSection(
            bonuses: release.storeBonuses, isForAnyEdition: release.editions.isEmpty == false,
            releaseTitle: release.title, open: open)

        WorksStoreSection(listings: release.stores)
    }
}
