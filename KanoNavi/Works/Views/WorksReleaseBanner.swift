import KanoNaviCore
import SwiftUI

/// The top of a release in a wide window: the picked edition's cover large on
/// a wash of its own colours, beside the format, the title, the unit, the
/// date and track count, the label and catalog number, and the editions to
/// pick from when there are several. An edition with more covers shows them
/// small under the large one, to pick the one shown there.
///
/// A banner too narrow for two editions side by side next to the cover puts
/// them below it, and one too narrow for the title there stacks everything.
struct WorksReleaseBanner: View {
    let release: WorksRelease
    let album: WorksReleaseAlbum
    let facts: [WorksFact]
    let pick: (Int) -> Void
    let open: (WorksImage) -> Void

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var editionTileWidth: CGFloat = 170
    /// The file of the cover picked, or `nil` for the edition's first.
    @State private var pickedCover: URL?

    private static let coverSide: CGFloat = 240
    /// The narrowest the title and facts get beside the cover.
    private static let summaryWidth: CGFloat = 280

    var body: some View {
        ViewThatFits(in: .horizontal) {
            // From the top with editions, so the tiles stay under the pointer
            // when the picked one brings more covers.
            HStack(alignment: hasEditions ? .top : .bottom, spacing: 28) {
                cover
                VStack(alignment: .leading, spacing: 16) {
                    summary
                    editions
                }
                .modifier(WrappingColumn(width: hasEditions ? twoTilesWidth : Self.summaryWidth))
            }
            if hasEditions {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .bottom, spacing: 28) {
                        cover
                        summary
                            .modifier(WrappingColumn(width: Self.summaryWidth))
                    }
                    editions
                }
            }
            VStack(alignment: .leading, spacing: 20) {
                cover
                summary
                editions
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            wash
        }
        .clipShape(.rect(cornerRadius: 20))
    }

    private var hasEditions: Bool { release.editions.count > 1 }

    private var twoTilesWidth: CGFloat {
        max(Self.summaryWidth, editionTileWidth * 2 + WorksEditionPicker.spacing)
    }

    /// The cover shown large.
    private var shownCover: WorksImage? {
        album.covers.first { $0.url == pickedCover } ?? album.covers.first
    }

    private var cover: some View {
        VStack(spacing: 14) {
            WorksHeroCover(image: shownCover, title: release.title, open: open)
                .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
                .frame(height: sharedCoverHeight)
            if album.covers.count > 1 {
                WorksCoverPicker(
                    covers: album.covers, shown: shownCover?.url, fallbackTitle: release.title
                ) { cover in
                    pickedCover = cover.url
                }
            }
        }
        .frame(width: Self.coverSide)
    }

    /// The height of the tallest of several covers, so the small ones stay
    /// where they are when another shape is picked.
    private var sharedCoverHeight: CGFloat? {
        guard album.covers.count > 1 else { return nil }
        return album.covers.map { cover in
            Self.coverSide * CGFloat(cover.height) / CGFloat(max(cover.width, 1))
        }.max()
    }

    /// Picks an edition, on its own cover.
    private func pickEdition(_ index: Int) {
        pickedCover = nil
        pick(index)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(WorksCodeLabels.format(release.format))
                    if release.digital {
                        Text(verbatim: "·")
                        Text(.Works.digital)
                    }
                }
                .font(.footnote.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                Text(verbatim: release.title)
                    .font(.largeTitle.bold())
                    .strikethrough(release.cancelled)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let unit = release.unit, unit.isEmpty == false {
                    Text(verbatim: unit)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    Text(verbatim: WorksDateFormat.date(release.date, locale: locale))
                    if album.tracks.isEmpty == false {
                        Text(verbatim: "·")
                        Text(.Works.trackCount(album.tracks.count))
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            if release.cancelled {
                WorksReleaseMarks(marks: [.cancelled])
            }
            if facts.isEmpty == false {
                HStack(alignment: .top, spacing: 32) {
                    ForEach(facts) { fact in
                        WorksFactRow(fact: fact)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var editions: some View {
        if hasEditions {
            WorksEditionPicker(
                summaries: WorksEditionSummary.summaries(of: release),
                releaseCover: release.covers.first, picked: album.edition?.index,
                minimumTileWidth: editionTileWidth, pick: pickEdition
            )
            .modifier(WrappingColumn(width: 0))
        }
    }

    /// The cover blurred into a wash of its colours, quieted so the text
    /// on it stays readable in light and dark.
    @ViewBuilder
    private var wash: some View {
        ZStack {
            Rectangle()
                .fill(.fill.quinary)
            if let image = shownCover {
                MediaImage(
                    decorative: MediaImageSource(url: image.url, width: image.width, height: image.height),
                    contentMode: .fill
                )
                .blur(radius: 50)
                .saturation(1.3)
                .opacity(0.85)
            }
            Rectangle()
                .fill(.background.opacity(0.4))
        }
        .accessibilityHidden(true)
    }
}

/// Takes the width offered, and asks for no more than `width` when the banner
/// looks for the arrangement that fits: what is inside wraps rather than
/// moving to the next one when a line is long.
private struct WrappingColumn: ViewModifier {
    let width: CGFloat

    func body(content: Content) -> some View {
        content.frame(minWidth: width, idealWidth: width, maxWidth: .infinity, alignment: .leading)
    }
}
