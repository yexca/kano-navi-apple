import SwiftUI

extension View {
    /// Opens the Mac's Settings window on the pane the window's router asks
    /// for. Does nothing elsewhere.
    func opensSettingsWindowOnRequest() -> some View {
        modifier(SettingsWindowOpener())
    }
}

private struct SettingsWindowOpener: ViewModifier {
    #if os(macOS)
        @Environment(AppRouter.self) private var router
        @Environment(SceneRouters.self) private var routers: SceneRouters?
        @Environment(\.openSettings) private var openSettings
    #endif

    func body(content: Content) -> some View {
        #if os(macOS)
            content
                .onChange(of: router.settingsWindowRequested, initial: true) { _, requested in
                    guard requested else { return }
                    router.settingsWindowRequested = false
                    routers?.settingsPane = router.settingsPane
                    openSettings()
                }
        #else
            content
        #endif
    }
}
