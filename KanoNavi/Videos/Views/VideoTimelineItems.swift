import KanoNaviCore
import SwiftUI

/// The timeline's videos by Japan month, or why there are none, and the row
/// that reads the next page, for a `VideoTimelineStack`. The first section
/// has no header, since the navigation subtitle names the section at the top;
/// each later one opens with its name, which scrolls with the videos. Each
/// item is identified by its `TimelineSlot`; rows that span the width are
/// section headers or footers, so a grid draws them across its columns.
struct VideoTimelineItems: View {
    let model: VideoTimelineModel
    let metrics: VideoTimelineMetrics

    @Environment(\.locale) private var locale

    var body: some View {
        if let listing = model.listing {
            let sections = model.sections
            ForEach(sections) { section in
                Section {
                    ForEach(section.cards) { card in
                        VideoTimelineItem(card: card)
                            .padding(.horizontal, metrics.itemInset)
                            .padding(.vertical, metrics.itemSpacing)
                            .id(TimelineSlot(sectionID: section.id, itemID: card.id))
                    }
                } header: {
                    if section.id != sections.first?.id {
                        header(for: section)
                    }
                }
            }
            if listing.items.isEmpty {
                fullWidth { note(.Videos.timelineEmpty) }
            } else if sections.isEmpty, listing.hasNext == false {
                fullWidth { note(.Videos.filterEmpty) }
            }
            if listing.hasNext {
                fullWidth {
                    // Follows every next-page read, so a page the filter
                    // hides still reads the next one while the row is on
                    // screen.
                    ArchiveMoreRow(
                        finishedReads: model.finishedMoreReads, isLoading: model.isLoadingMore,
                        failed: model.moreFailure != nil, loadMore: model.loadMore
                    )
                    .padding(.horizontal, metrics.itemInset)
                    .padding(.vertical)
                }
            }
        } else if model.notice == nil {
            fullWidth {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(.Archive.loading)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, metrics.itemInset)
                .padding(.vertical)
            }
        }
    }

    /// A row across the whole timeline, as a footer of a section of its own.
    private func fullWidth(@ViewBuilder _ content: () -> some View) -> some View {
        Section {
        } footer: {
            content()
        }
    }

    /// A section's name, set apart from the videos before it.
    private func header(for section: VideoTimelineSection) -> some View {
        section.title(locale: locale)
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, metrics.itemInset)
            .padding(.top, 24)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func note(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, metrics.itemInset)
            .padding(.vertical)
    }
}
