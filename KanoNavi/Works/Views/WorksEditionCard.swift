import KanoNaviCore
import SwiftUI

/// The picked edition's details as a card in a wide window: its facts, what
/// is in the package, its discs, its store bonuses and its store pages. Its
/// covers and tracks are the page's own.
struct WorksEditionCard: View {
    let summary: WorksEditionSummary
    let details: [WorksReleaseAlbum.Detail]
    let discPhotos: [WorksImage]
    /// The release's title, read for an uncaptioned image of an unnamed edition.
    let releaseTitle: String
    let open: (WorksImage) -> Void

    @ContentLocaleSetting private var contentLocale

    var body: some View {
        let edition = summary.edition
        let name = edition.name?.resolved(for: contentLocale)?.text
        WorksDetailCard(title: title(name: name)) {
            ForEach(details, id: \.self) { detail in
                if detail != details.first {
                    Divider()
                }
                switch detail {
                case .facts:
                    if edition.cancelled {
                        WorksReleaseMarks(marks: [.cancelled])
                    }
                    WorksFactTable(facts: summary.facts)
                case .package:
                    WorksPackageBonuses(bonuses: edition.bonuses, images: edition.bonusImages, open: open)
                case .discPhotos:
                    WorksLabeledStrip(
                        title: .Works.discPhotos, images: discPhotos, fallbackTitle: name ?? releaseTitle,
                        open: open)
                case .storeBonuses:
                    WorksLabeledBlock(title: .Works.storeBonuses) {
                        ForEach(WorksStoreBonusGroup.groups(of: edition.storeBonuses)) { group in
                            WorksStoreBonusGroupView(
                                group: group, fallbackTitle: name ?? releaseTitle, open: open)
                        }
                    }
                case .stores:
                    WorksLabeledBlock(title: .Works.stores) {
                        WorksStoreGrid(listings: edition.stores)
                    }
                }
            }
        }
    }

    private func title(name: String?) -> Text {
        if let name {
            Text(.Works.editionNamed(name))
        } else {
            Text(.Works.editionNumbered(summary.index + 1))
        }
    }
}
