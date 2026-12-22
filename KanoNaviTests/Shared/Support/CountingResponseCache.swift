import KanoNaviCore
import Synchronization

/// An empty response cache that counts the reads made on the caller's
/// thread.
final class CountingResponseCache: ResponseCache {
    private let reads = Mutex(0)

    var immediateReads: Int { reads.withLock { $0 } }

    func load(key: String) async -> CachedResponse? { nil }
    func save(_ response: CachedResponse, key: String) async {}
    func remove(key: String) async {}

    func loadImmediately(key: String) -> CachedResponse? {
        reads.withLock { $0 += 1 }
        return nil
    }
}
