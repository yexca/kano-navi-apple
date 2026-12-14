import SwiftUI

/// One window of the app: `RootView` with a router of its own, so each window
/// keeps its own tab and navigation.
struct SceneRoot: View {
    @State private var router: AppRouter

    /// - Parameter routers: The app's routers, which make this window's
    ///   router with any route its launch asked for.
    init(routers: SceneRouters) {
        _router = State(initialValue: routers.makeRouter())
    }

    var body: some View {
        RootView()
            .environment(router)
            .mediaViewerHost()
    }
}
