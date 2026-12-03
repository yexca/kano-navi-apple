import Foundation
import KanoNaviCore
import Observation
import UserNotifications

/// Gives each of the app's windows its own `AppRouter`, so each keeps its own
/// tab and navigation, and passes on the routes that reach the app as a
/// whole.
///
/// A window's own links arrive through its `onOpenURL` and go to its router.
/// A launch's route, which `AppDelegate` reads while a scene connects, goes to
/// the router of the window that scene opens. A tapped notification goes to
/// the window that was active last, or to the first window when none is open
/// yet.
///
/// The Mac's Settings window is one for the whole app; its pane is kept here.
@Observable
final class SceneRouters {
    /// The pane the Settings window shows.
    var settingsPane = SettingsPane.general

    @ObservationIgnored private let showsSidebar: Bool?
    @ObservationIgnored private let usesAppWindows: Bool
    /// The routers of the open windows, the one active last at the end.
    @ObservationIgnored private var routers: [WeakRouter] = []
    /// A route that arrived before a window opened, and whether it is the
    /// launch's own, which SwiftUI or the notification delegate delivers
    /// again.
    @ObservationIgnored private var pending: (route: NotificationRoute, atLaunch: Bool)?
    @ObservationIgnored private var notificationDelegate: NotificationCenterDelegateProxy?

    /// - Parameters:
    ///   - showsSidebar: The presentation, where the platform fixes it.
    ///   - usesAppWindows: Whether Settings and About open in windows of
    ///     their own.
    init(showsSidebar: Bool? = nil, usesAppWindows: Bool = false) {
        self.showsSidebar = showsSidebar
        self.usesAppWindows = usesAppWindows
    }

    /// A router for a window that is opening. It opens the route that
    /// arrived for it.
    func makeRouter() -> AppRouter {
        let router = AppRouter(showsSidebar: showsSidebar, usesAppWindows: usesAppWindows)
        if let pending {
            self.pending = nil
            if pending.atLaunch {
                router.openAtLaunch(pending.route)
            } else {
                router.open(pending.route)
            }
        }
        routers.removeAll { $0.router == nil }
        routers.append(WeakRouter(router: router))
        return router
    }

    /// Keeps the route a connecting scene asks for, for the window it opens.
    func openAtLaunch(_ route: NotificationRoute) {
        pending = (route, atLaunch: true)
    }

    /// Opens `route` in the window that was active last.
    func open(_ route: NotificationRoute) {
        routers.removeAll { $0.router == nil }
        if let router = routers.last?.router {
            router.open(route)
        } else if let pending, pending.atLaunch, pending.route == route {
            // The launch's own route, delivered again before its window
            // opened: the window opens it once, without waiting for another.
            self.pending = (route, atLaunch: false)
        } else {
            pending = (route, atLaunch: false)
        }
    }

    /// Records that `router`'s window became active.
    func sceneBecameActive(_ router: AppRouter) {
        routers.removeAll { $0.router == nil || $0.router === router }
        routers.append(WeakRouter(router: router))
    }

    /// Sends notification taps and iOS's "Configure in Kano Navi" button to
    /// the window that was active last.
    func routeNotificationTaps() {
        let delegate = NotificationCenterDelegateProxy { [weak self] route in
            self?.open(route)
        }
        notificationDelegate = delegate
        UNUserNotificationCenter.current().delegate = delegate
    }
}

private struct WeakRouter {
    weak var router: AppRouter?
}
