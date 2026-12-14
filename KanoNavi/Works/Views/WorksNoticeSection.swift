import SwiftUI

/// The notice of a Works detail whose collection is not a fresh read, as a
/// list section; nothing while the read is fresh.
struct WorksNoticeSection: View {
    let notice: DocumentNotice?
    let reload: () async -> Void

    var body: some View {
        if let notice {
            Section {
                DocumentStatusNotice(notice: notice, reload: reload)
            }
        }
    }
}
