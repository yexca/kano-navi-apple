import KanoNaviCore
import SwiftUI

/// The Works entry's content: rows on a phone (`WorksHomeRows`), shelves in
/// a wide window (`WorksHomeShelves`). How current the collection is sits
/// behind the info button.
struct WorksHomeList: View {
    let works: WorksResponse
    /// The upload list, or `nil` while its read has no value.
    let uploadList: WorksUploadListResponse?
    /// The stored covers and newer videos, or `nil` while that read has no value.
    let storedUploads: WorksUploadsResponse?
    let notice: DocumentNotice?
    let reload: () async -> Void
    /// The Japan date On This Day matches; today unless a preview sets it.
    var today: JapanDate = .today

    @Environment(\.worksLayout) private var layout
    @State private var isShowingInfo = false

    var body: some View {
        let uploads = WorksUploadCard.newestFirst(list: uploadList, stored: storedUploads)
        let onThisDay = WorksOnThisDay(
            releases: works.personal, participation: works.participation, uploads: uploads, today: today)
        Group {
            switch layout {
            case .list:
                WorksHomeRows(
                    works: works, uploads: uploads, onThisDay: onThisDay, notice: notice, reload: reload)
            case .shelves:
                WorksHomeShelves(
                    works: works, uploads: uploads, onThisDay: onThisDay, notice: notice, reload: reload)
            }
        }
        .refreshableScreen {
            await reload()
        }
        .toolbar {
            ToolbarItem(placement: .barTrailing) {
                Button(.Works.info, systemImage: "info.circle") {
                    isShowingInfo = true
                }
                .accessibilityIdentifier("works.info")
            }
        }
        .sheet(isPresented: $isShowingInfo) {
            WorksInfoSheet(updatedAt: works.updatedAt)
        }
    }
}

#Preview {
    NavigationStack {
        WorksHomeList(
            works: WorksPreviewData.works, uploadList: WorksPreviewData.uploadList,
            storedUploads: WorksPreviewData.uploads, notice: nil, reload: {},
            today: JapanDate(year: 2026, month: 5, day: 5))
    }
    .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
}
