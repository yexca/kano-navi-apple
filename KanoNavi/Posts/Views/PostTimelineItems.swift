import KanoNaviCore
import SwiftUI

/// The timeline's blocks by Japan month, each in its own card, or why there
/// are none, and the row that reads the next page, for a scroll target lazy
/// stack. The first month has no header, since the navigation subtitle
/// names the month at the top; each later one opens with its name, which
/// scrolls with the cards. Each card is identified by its `TimelineSlot`.
struct PostTimelineItems: View {
    let model: PostTimelineModel
    /// Opens the viewer over a post's, a quote's or a status's images.
    let openImage: (PostGallery, PostImage) -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        if let listing = model.listing {
            let sections = model.sections
            ForEach(sections) { section in
                Section {
                    ForEach(section.blocks) { block in
                        PostTimelineCard(block: block, openImage: openImage)
                            .id(TimelineSlot(sectionID: section.id, itemID: block.id))
                    }
                } header: {
                    if section.id != sections.first?.id {
                        header(for: section)
                    }
                }
            }
            if listing.items.isEmpty {
                note(model.kind.emptyNote(forAccount: model.account != nil))
            }
            if listing.hasNext {
                ArchiveMoreRow(
                    finishedReads: model.finishedMoreReads, isLoading: model.isLoadingMore,
                    failed: model.moreFailure != nil, loadMore: model.loadMore
                )
                .padding()
            }
        } else if model.notice == nil {
            HStack(spacing: 8) {
                ProgressView()
                Text(.Archive.loading)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
    }

    /// A month's name, set apart from the cards before it.
    private func header(for section: PostTimelineSection) -> some View {
        Text(verbatim: section.month.first.monthTitle(locale: locale))
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func note(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
    }
}
