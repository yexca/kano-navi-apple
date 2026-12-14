import SwiftUI

extension EnvironmentValues {
    /// The Works documents of the enclosing navigation stack; `nil` outside
    /// one that `moreStack(for:path:)` sets up.
    @Entry var worksDocuments: WorksDocumentsCache?
}

extension View {
    /// Registers the screens the Works entry opens on the enclosing
    /// `NavigationStack`. Apply it to the stack's root view: on a Mac, a
    /// registration inside the Works entry stopped being visible to its
    /// links after its tab was shown again and the sidebar was hidden.
    func worksDestinations() -> some View {
        modifier(WorksDestinationRegistration())
    }
}

private struct WorksDestinationRegistration: ViewModifier {
    @Environment(\.services) private var services
    @Environment(\.worksDocuments) private var cache

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: WorksDestination.self) { destination in
                if let services, let cache {
                    WorksDestinationScreen(
                        destination: destination, documents: cache.documents(for: services.client))
                }
            }
    }
}

/// The screen for one `WorksDestination`, reading the stack's Works
/// documents.
private struct WorksDestinationScreen: View {
    let destination: WorksDestination
    let documents: WorksDocuments

    var body: some View {
        switch destination {
        case .releases: WorksReleasesScreen(model: documents.works)
        case .release(let id): WorksReleasePage(model: documents.works, releaseID: id)
        case .participation: WorksParticipationScreen(model: documents.works)
        case .participationWork(let id): WorksParticipationPage(model: documents.works, workID: id)
        case .uploads: WorksUploadsScreen(list: documents.uploadList, stored: documents.storedUploads)
        }
    }
}
