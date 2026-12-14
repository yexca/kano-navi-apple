import KanoNaviCore
import SwiftUI

/// The Works screen the More tab opens: Kano's releases, the works she took
/// part in and her uploads. See `docs/architecture/archives.md`.
///
/// It sits at the root of a sidebar tab's `NavigationStack` or is pushed on
/// the More tab's; the stack registers the screens it opens
/// (`worksDestinations()`) and holds the documents they share.
struct WorksView: View {
    @Environment(\.services) private var services
    @Environment(\.worksDocuments) private var documents

    var body: some View {
        ZStack {
            if let services, let documents {
                WorksHomeScreen(documents: documents.documents(for: services.client))
                    // Another server starts the screen over.
                    .id(services.client.baseURL)
            }
        }
        .navigationTitle(.Works.title)
        .inlineNavigationTitle()
    }
}
