import Foundation
import KanoNaviCore

/// The three documents the Works entry reads, shared by the entry and the
/// screens it opens, so moving between them reads nothing again: the
/// collection, the upload list and the stored uploads.
final class WorksDocuments {
    let baseURL: URL
    let works: DocumentModel<WorksRequest>
    let uploadList: DocumentModel<WorksUploadListRequest>
    let storedUploads: DocumentModel<WorksUploadsRequest>

    init(client: APIClient) {
        baseURL = client.baseURL
        works = DocumentModel(client: client, request: WorksRequest())
        uploadList = DocumentModel(client: client, request: WorksUploadListRequest())
        storedUploads = DocumentModel(client: client, request: WorksUploadsRequest())
    }

    /// Reads the two upload documents unless fresh ones are held, at the same
    /// time.
    func loadUploads() async {
        async let listRead: Void = uploadList.load()
        async let storedRead: Void = storedUploads.load()
        _ = await (listRead, storedRead)
    }

    /// Reads all three documents again, at the same time.
    func reload() async {
        async let worksRead: Void = works.reload()
        async let listRead: Void = uploadList.reload()
        async let storedRead: Void = storedUploads.reload()
        _ = await (worksRead, listRead, storedRead)
    }
}

/// The Works documents of one navigation stack, for the server it reads.
/// The stack keeps one, so the Works entry at its root and the screens
/// registered on the stack share the same documents.
final class WorksDocumentsCache {
    private var current: WorksDocuments?

    /// The documents for `client`'s server: the ones held while it is the
    /// same server, and new ones for another, which start over.
    func documents(for client: APIClient) -> WorksDocuments {
        if let current, current.baseURL == client.baseURL {
            return current
        }
        let documents = WorksDocuments(client: client)
        current = documents
        return documents
    }
}
