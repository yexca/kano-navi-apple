import KanoNaviCore
import SwiftUI

/// The Works entry: reads the collection, the upload list and the stored
/// uploads, which the screens it opens share (`WorksDocuments`).
///
/// The collection is the entry's document. The two upload reads only add
/// Latest Uploads and the uploads of On This Day, so the entry shows
/// without them while they run or after they fail; Uploads says why when
/// it opens.
///
/// Opening the entry reads all three again, since the service adds newer
/// videos to the stored uploads every day; what was read before stays on
/// screen meanwhile. Coming back from a screen it opened reads nothing again.
struct WorksHomeScreen: View {
    let documents: WorksDocuments

    /// Whether this visit has asked for its reads.
    @State private var hasOpened = false

    var body: some View {
        DocumentView(model: documents.works) { works in
            WorksHomeList(
                works: works, uploadList: documents.uploadList.value,
                storedUploads: documents.storedUploads.value, notice: documents.works.notice,
                reload: documents.reload)
        }
        .task {
            if hasOpened {
                await documents.loadUploads()
            } else {
                hasOpened = true
                await documents.reload()
            }
        }
    }
}
