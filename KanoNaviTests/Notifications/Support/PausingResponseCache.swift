import Foundation
import KanoNaviCore

/// A response cache that holds a read of the saved dashboard at
/// `CheckpointPause.Point.cachedDashboard`, after it read the entry.
nonisolated final class PausingResponseCache: ResponseCache {
    private let saved: any ResponseCache
    private let pause: CheckpointPause

    init(saved: any ResponseCache, pause: CheckpointPause) {
        self.saved = saved
        self.pause = pause
    }

    func load(key: String) async -> CachedResponse? {
        let loaded = await saved.load(key: key)
        if key.contains("/api/dashboard") {
            await pause.pass(.cachedDashboard)
        }
        return loaded
    }

    func save(_ response: CachedResponse, key: String) async {
        await saved.save(response, key: key)
    }

    func remove(key: String) async {
        await saved.remove(key: key)
    }

    func loadImmediately(key: String) -> CachedResponse? {
        saved.loadImmediately(key: key)
    }
}
