import KanoNaviCore
import SwiftUI

/// The top of a release in a wide window: the cover large on a wash of its
/// own colours, beside the format, the title, the unit, the date and track
/// count, the label and catalog number, and the other covers.
struct WorksReleaseBanner: View {
    let release: WorksRelease
    let facts: [WorksFact]
    let open: (WorksImage) -> Void

    @Environment(\.locale) private var locale

    private static let coverSide: CGFloat = 240

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: 28) {
                cover
                summary
                    .frame(minWidth: 280, maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 20) {
                cover
                summary
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            wash
        }
        .clipShape(.rect(cornerRadius: 20))
    }

    private var cover: some View {
        WorksHeroCover(image: release.covers.first, title: release.title, open: open)
            .frame(width: Self.coverSide)
            .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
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
                    if release.tracks.isEmpty == false {
                        Text(verbatim: "·")
                        Text(.Works.trackCount(release.tracks.count))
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
            if release.covers.count > 1 {
                WorksImageStrip(
                    images: Array(release.covers.dropFirst()), fallbackTitle: release.title, open: open)
            }
        }
    }

    /// The cover blurred into a wash of its colours, quieted so the text
    /// on it stays readable in light and dark.
    @ViewBuilder
    private var wash: some View {
        ZStack {
            Rectangle()
                .fill(.fill.quinary)
            if let image = release.covers.first {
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
