import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// A card to the older or the newer article, with that article's picture,
/// title and date when the article list is at hand.
struct LineBlogNeighborButton: View {
    let direction: LineBlogNeighborDirection
    let summary: LineBlogPostSummary?
    let display: LineBlogTranslationDisplay
    let action: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                if let summary {
                    LineBlogThumbnail(media: summary.thumbnail, cornerRadius: 0)
                        .frame(height: 96)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Label {
                        Text(direction.label)
                    } icon: {
                        Image(systemName: direction.systemImage)
                    }
                    .labelStyle(.compact)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tint)
                    if let summary {
                        LineBlogNeighborTitle(title: LineBlogTitle(summary.title, display: display))
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                        Text(
                            verbatim: JSTTimeFormat.day(
                                JapanDate.date(from: summary.published), locale: locale, includesYear: true)
                        )
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .padding(12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.fill.quaternary)
            .clipShape(.rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
