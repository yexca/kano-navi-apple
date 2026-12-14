import KanoNaviCore
import SwiftUI

/// One edition of a release as a card in a wide window: what sets it
/// apart, its covers, what is in the package, its store bonuses, its own
/// track list when that differs from the shared one, its discs and its
/// store pages.
struct WorksEditionCard: View {
    let summary: WorksEditionSummary
    /// The release's title, read for an uncaptioned image of an unnamed edition.
    let releaseTitle: String
    let open: (WorksImage) -> Void

    @ContentLocaleSetting private var contentLocale
    @ScaledMetric(relativeTo: .body) private var factWidth: CGFloat = 130

    var body: some View {
        let edition = summary.edition
        let name = edition.name?.resolved(for: contentLocale)?.text
        let fallbackTitle = name ?? releaseTitle
        WorksDetailCard(title: title(name: name)) {
            if edition.cancelled {
                WorksReleaseMarks(marks: [.cancelled])
            }
            if edition.covers.isEmpty == false {
                WorksImageStrip(images: edition.covers, fallbackTitle: fallbackTitle, open: open)
            }
            if summary.facts.isEmpty == false {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: factWidth), spacing: 16, alignment: .topLeading)],
                    alignment: .leading, spacing: 12
                ) {
                    ForEach(summary.facts) { fact in
                        WorksFactRow(fact: fact)
                    }
                }
            }
            if edition.bonuses.isEmpty == false || edition.bonusImages.isEmpty == false {
                Divider()
                WorksPackageBonuses(bonuses: edition.bonuses, images: edition.bonusImages, open: open)
            }
            if edition.storeBonuses.isEmpty == false {
                Divider()
                ForEach(edition.storeBonuses.enumerated(), id: \.offset) { _, bonus in
                    WorksStoreBonusRow(bonus: bonus, fallbackTitle: fallbackTitle, open: open)
                }
            }
            if let tracks = summary.tracks {
                Divider()
                DisclosureGroup {
                    WorksTrackStack(tracks: tracks)
                } label: {
                    Text(.Works.fullTrackList(tracks.count))
                        .font(.subheadline.weight(.semibold))
                }
            }
            if summary.discs.isEmpty == false {
                Divider()
                WorksLabeledStrip(
                    title: .Works.discPhotos, images: summary.discs.map(\.image),
                    fallbackTitle: fallbackTitle,
                    open: open)
            }
            if WorksStoreGrid.hasLinks(edition.stores) {
                Divider()
                WorksStoreGrid(listings: edition.stores)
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
