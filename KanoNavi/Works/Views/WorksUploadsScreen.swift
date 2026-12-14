import KanoNaviCore
import SwiftUI

/// The uploads: the collection's list joined with the covers and videos
/// the service stores, and the videos newer than the collection above it.
///
/// Two reads feed it, both owned by the Works entry, which starts them, so
/// opening the screen reads nothing again. The list is the screen's
/// document; the stored data only adds to it, so the list shows on its own
/// while that read runs or after it fails. A wide window shows the uploads
/// as a grid of tiles.
struct WorksUploadsScreen: View {
    let list: DocumentModel<WorksUploadListRequest>
    let stored: DocumentModel<WorksUploadsRequest>

    @Environment(\.worksLayout) private var layout
    @State private var kind: String?
    @State private var order = WorksOrder.newestFirst
    @State private var query = ""

    /// Whether the query filters the list: one of spaces alone does not.
    private var isSearching: Bool {
        query.contains { $0.isWhitespace == false }
    }

    var body: some View {
        DocumentView(model: list) { uploads in
            let catalog = WorksUploadCatalog(list: uploads, stored: stored.value).searching(query)
            let recent = isSearching ? nil : WorksRecentUploads(stored.value)
            switch layout {
            case .list:
                WorksUploadsList(
                    catalog: catalog, recent: recent, kind: $kind, order: order, isSearching: isSearching,
                    listNotice: list.notice, storedNotice: stored.notice, reload: reload)
            case .shelves:
                WorksUploadsGrid(
                    catalog: catalog, recent: recent, kind: $kind, order: order, isSearching: isSearching,
                    listNotice: list.notice, storedNotice: stored.notice, reload: reload)
            }
        }
        .task {
            await stored.load()
        }
        // A search starts from every kind: the kind chosen before may have
        // no match, and its choice is then not among the ones shown.
        .onChange(of: query) {
            kind = nil
        }
        .searchable(
            text: $query, placement: .alwaysInBar,
            prompt: Text(.Works.uploadsSearchPrompt)
        )
        .navigationTitle(.Works.areaUploads)
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .barTrailing) {
                WorksOrderMenu(order: $order)
            }
        }
    }

    /// Reads both documents again, at the same time.
    private func reload() async {
        async let listRead: Void = list.reload()
        async let storedRead: Void = stored.reload()
        _ = await (listRead, storedRead)
    }
}
