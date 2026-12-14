import KanoNaviCore
import SwiftUI

/// The Uploads screen's content in a wide window: notices, the newer
/// videos and each year's uploads as a grid of tiles, as many abreast as
/// the width holds, under the same kind filter as the list.
struct WorksUploadsGrid: View {
    let catalog: WorksUploadCatalog
    /// The videos newer than the collection; `nil` without any or while searching.
    let recent: WorksRecentUploads?
    @Binding var kind: String?
    let order: WorksOrder
    /// Whether a search query narrows the catalog.
    let isSearching: Bool
    let listNotice: DocumentNotice?
    /// Why the covers and newer videos are not a fresh read.
    let storedNotice: DocumentNotice?
    let reload: () async -> Void

    @ScaledMetric(relativeTo: .body) private var tileWidth: CGFloat = 280

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: tileWidth), spacing: 12, alignment: .top)]
    }

    var body: some View {
        let groups = catalog.groups(kind: kind, order: order)
        let showsCovers = catalog.showsCovers(kind: kind)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                if let listNotice {
                    DocumentStatusNotice(notice: listNotice, reload: reload)
                } else if let storedNotice {
                    // One notice is enough when both reads failed: the list's
                    // says the page is not current.
                    WorksStoredNotice(notice: storedNotice, reload: reload)
                }

                if let recent {
                    WorksRecentGrid(recent: recent, columns: columns)
                }

                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: 12) {
                        WorksYearHeader(year: group.year, count: group.items.count)
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                            ForEach(group.items) { item in
                                WorksUploadRow(item: item, showsCover: showsCovers)
                                    .worksTile()
                            }
                        }
                    }
                }

                if let empty = WorksUploadsEmptyState(
                    isEmpty: groups.isEmpty, isSearching: isSearching, kind: kind)
                {
                    WorksUploadsEmptyView(state: empty)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
        // On the scroll view alone: around the bar, the filter row's own
        // scroll view would take a refresh control's room and hide its chips.
        .refreshableScreen {
            await reload()
        }
        .safeAreaBar(edge: .top) {
            // Full width: the row scrolls from edge to edge and insets itself.
            ArchiveFilterRow(options: catalog.options, selection: $kind, title: .Works.filterKind)
        }
        // A firm edge under the chips, so tiles never show through them.
        .scrollEdgeEffectStyle(.hard, for: .top)
    }
}

#Preview {
    @Previewable @State var kind: String?
    NavigationStack {
        WorksUploadsGrid(
            catalog: WorksUploadCatalog(list: WorksPreviewData.uploadList, stored: WorksPreviewData.uploads),
            recent: WorksRecentUploads(WorksPreviewData.uploads),
            kind: $kind, order: .newestFirst, isSearching: false, listNotice: nil, storedNotice: .loadFailed
        ) {}
    }
    .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
    .frame(width: 900, height: 700)
}
