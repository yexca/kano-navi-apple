import KanoNaviCore
import SwiftUI

@main
struct KanoNaviApp: App {
    #if os(iOS)
        @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif
    @State private var session: AppSession
    @State private var routers: SceneRouters

    init() {
        // Reading the configuration here makes a build with a missing or
        // invalid API base URL fail at launch, not on its first request.
        #if DEBUG
            // A test run reads reserved servers instead (`TestLaunch`).
            let session = TestLaunch.current?.makeSession() ?? AppSession()
        #else
            let session = AppSession()
        #endif
        #if os(macOS)
            // A Mac window always shows the tabs in a sidebar, and Settings
            // and About open in windows of their own.
            let routers = SceneRouters(showsSidebar: true, usesAppWindows: true)
        #else
            let routers = SceneRouters()
        #endif
        routers.routeNotificationTaps()

        _session = State(initialValue: session)
        _routers = State(initialValue: routers)
        #if os(iOS)
            // The delegate hands a launch's URL or notification to the window
            // its scene opens, while the scene is configured, before anything
            // is drawn.
            appDelegate.routers = routers
        #endif
    }

    var body: some Scene {
        #if os(iOS)
            let notifications = session.notifications
        #endif
        WindowGroup {
            #if DEBUG
                if TestLaunch.current?.drawsScreens == false {
                    // The unit-test host: nothing on screen starts any work.
                    Color.clear
                } else {
                    sceneRoot
                }
            #else
                sceneRoot
            #endif
        }
        .commands {
            RefreshCommands()
            ScheduleCommands()
            #if os(macOS)
                CommandGroup(replacing: .newItem) {}
                AboutCommands()
            #endif
        }
        #if os(iOS)
            .backgroundTask(.appRefresh(notifications.backgroundTaskIdentifier)) {
                await notifications.performBackgroundRefresh()
            }
        #else
            .defaultSize(width: 1100, height: 760)
        #endif

        #if os(macOS)
            // App menu ▸ Settings… (⌘,) opens this window.
            Settings {
                SettingsWindow()
                    .sessionEnvironment(session)
                    .environment(routers)
            }

            Window(Text(.More.aboutWindowTitle), id: AboutCommands.windowID) {
                AboutView()
                    .sessionEnvironment(session)
                    .toolbar(removing: .title)
                    .windowMinimizeBehavior(.disabled)
                    .frame(width: 420, height: 420)
            }
            .windowResizability(.contentSize)
            .restorationBehavior(.disabled)
            // App menu ▸ About opens it; the Window menu does not list it.
            .commandsRemoved()
            // A link opens in the main window, never here.
            .handlesExternalEvents(matching: [])
        #endif
    }

    private var sceneRoot: some View {
        SceneRoot(routers: routers)
            .sessionEnvironment(session)
            .environment(routers)
            #if os(macOS)
                .frame(minWidth: 720, minHeight: 520)
                // One window: a link or notification opens in it
                // instead of in a new one.
                .handlesExternalEvents(preferring: ["*"], allowing: ["*"])
            #endif
    }
}
