import KanoNaviCore
import SwiftUI

/// An edition's record as list rows: its covers when the release's do not
/// show them, what sets it apart, what is in the package, its store bonuses,
/// the tracks it adds, its discs and its store pages.
struct WorksEditionRows: View {
    let summary: WorksEditionSummary
    /// The release's title, read for an uncaptioned image of an unnamed edition.
    let releaseTitle: String
    let open: (WorksImage) -> Void

    @ContentLocaleSetting private var contentLocale

    var body: some View {
        let edition = summary.edition
        let fallbackTitle = edition.name?.resolved(for: contentLocale)?.text ?? releaseTitle
        if edition.cancelled {
            WorksReleaseMarks(marks: [.cancelled])
        }
        if summary.covers.isEmpty == false {
            WorksImageStrip(images: summary.covers, fallbackTitle: fallbackTitle, open: open)
        }
        ForEach(summary.facts) { fact in
            WorksFactRow(fact: fact)
        }
        if edition.bonuses.isEmpty == false || edition.bonusImages.isEmpty == false {
            WorksPackageBonuses(bonuses: edition.bonuses, images: edition.bonusImages, open: open)
        }
        ForEach(WorksStoreBonusGroup.groups(of: edition.storeBonuses)) { group in
            WorksStoreBonusGroupView(group: group, fallbackTitle: fallbackTitle, open: open)
        }
        if let added = summary.addedTracks {
            Text(.Works.addedTracks(added.count))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            WorksTrackRows(tracks: added)
        } else if let tracks = summary.tracks {
            DisclosureGroup {
                WorksTrackRows(tracks: tracks)
            } label: {
                Text(.Works.fullTrackList(tracks.count))
            }
        }
        if summary.discs.isEmpty == false {
            WorksLabeledStrip(
                title: .Works.discPhotos, images: summary.discs.map(\.image), fallbackTitle: fallbackTitle,
                open: open)
        }
        WorksStoreRows(listings: edition.stores)
    }
}
