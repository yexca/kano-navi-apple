import Foundation
import KanoNaviCore

/// Something that refreshes while the app is on screen.
protocol LiveRefreshing: AnyObject {
    func start()
    func stop()
}

extension DashboardStore: LiveRefreshing {}

/// Runs the live refresh while any of the app's scenes is active.
///
/// Every window of the app reads one dashboard store. Each window reports
/// whether its scene is active; the store starts when the first one becomes
/// active and stops once none is. A window that goes inactive (Slide Over,
/// another window in front) or into the background leaves the refresh running
/// for a window still on screen.
final class SceneActivity {
    private var activeScenes: Set<UUID> = []
    private var target: any LiveRefreshing

    init(refreshing target: any LiveRefreshing) {
        self.target = target
    }

    var isAnySceneActive: Bool {
        !activeScenes.isEmpty
    }

    /// Records whether `scene` is active, starting or stopping the refresh
    /// when that changes whether any scene is.
    func setScene(_ scene: UUID, isActive: Bool) {
        let wasAnySceneActive = isAnySceneActive
        if isActive {
            activeScenes.insert(scene)
        } else {
            activeScenes.remove(scene)
        }
        switch (wasAnySceneActive, isAnySceneActive) {
        case (false, true):
            target.start()
        case (true, false):
            target.stop()
        default:
            break
        }
    }

    /// Stops the current refresh and hands over to `newTarget`, which starts
    /// at once while a scene is active.
    func replaceTarget(with newTarget: any LiveRefreshing) {
        target.stop()
        target = newTarget
        if isAnySceneActive {
            newTarget.start()
        }
    }
}
