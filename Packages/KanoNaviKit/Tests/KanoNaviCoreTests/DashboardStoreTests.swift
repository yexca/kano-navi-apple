import Foundation
import Testing

@testable import KanoNaviCore

@MainActor
struct DashboardStoreTests {
    private func fixture() throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "dashboard", withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func dashboardData(revision: Int? = nil, transition: String? = nil) throws -> Data {
        var object = try #require(JSONSerialization.jsonObject(with: fixture()) as? [String: Any])
        if let revision {
            var meta = try #require(object["meta"] as? [String: Any])
            meta["revision"] = revision
            object["meta"] = meta
        }
        if let transition {
            var projection = try #require(object["projection"] as? [String: Any])
            projection["nextTransitionAt"] = transition
            object["projection"] = projection
        }
        return try JSONSerialization.data(withJSONObject: object)
    }

    private func api(transport: any APITransport) throws -> APIClient {
        try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: MemoryResponseCache()
        )
    }

    private func waitForSnapshot(_ store: DashboardStore) async throws {
        let settled = await Eventually.wait { store.snapshot != nil && store.phase == .idle }
        try #require(settled, "No snapshot with an idle phase; the phase is \(store.phase)")
        // Lets the store finish the turn that published the snapshot.
        for _ in 0..<20 {
            await Task.yield()
        }
        try await Task.sleep(for: .milliseconds(1))
    }

    private func waitForRevision(_ store: DashboardStore, _ revision: Int) async throws {
        await Eventually.wait { store.snapshot?.meta.revision == revision && store.phase == .idle }
        #expect(store.snapshot?.meta.revision == revision)
    }

    private func waitForRequests(
        _ transport: SequenceTransport,
        count: Int
    ) async throws {
        if await Eventually.wait(until: { await transport.requestCount() >= count }) == false {
            Issue.record("Timed out waiting for \(count) requests")
        }
    }

    /// Waits until the store's loop sleeps until `deadline`, so that
    /// advancing the clock past it wakes the loop instead of moving its
    /// deadline.
    private func waitForSleeper(_ clock: ManualRefreshClock, until deadline: Date) async {
        await Eventually.wait { clock.hasSleeper(until: deadline) }
        #expect(clock.hasSleeper(until: deadline))
    }

    private func waitForPhase(_ store: DashboardStore, _ expected: DashboardPhase) async {
        await Eventually.wait { store.phase == expected }
        #expect(store.phase == expected)
    }

    @Test func failureKeepsLastGoodSnapshot() async throws {
        let data = try fixture()
        let transport = SequenceTransport([
            .success(TransportResponse(data: data, statusCode: 200)),
            .failure(URLError(.notConnectedToInternet)),
        ])
        let store = DashboardStore(client: try api(transport: transport))
        await store.refresh()
        let previous = try #require(store.snapshot)
        await store.refresh()
        #expect(store.snapshot == previous)
        #expect(store.phase == .failed(.offline))
    }

    @Test func incompatibleRefreshKeepsLastGoodSnapshot() async throws {
        let valid = try fixture()
        var object = try #require(JSONSerialization.jsonObject(with: valid) as? [String: Any])
        var projection = try #require(object["projection"] as? [String: Any])
        projection["version"] = 2
        object["projection"] = projection
        let incompatible = try JSONSerialization.data(withJSONObject: object)
        let transport = SequenceTransport([
            .success(TransportResponse(data: valid, statusCode: 200)),
            .success(TransportResponse(data: incompatible, statusCode: 200)),
        ])
        let store = DashboardStore(client: try api(transport: transport))
        await store.refresh()
        let previous = try #require(store.snapshot)
        await store.refresh()
        #expect(store.snapshot == previous)
        #expect(store.phase == .failed(.incompatible))
        #expect(store.isIncompatible)
    }

    @Test func changedRevisionTriggersReload() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z")))
        let transport = SequenceTransport([
            .success(TransportResponse(data: try fixture(), statusCode: 200)),
            .success(TransportResponse(data: Data("{\"revision\":2}".utf8), statusCode: 200)),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let store = DashboardStore(client: try api(transport: transport), clock: clock)
        store.start()
        try await waitForRequests(transport, count: 1)
        try await waitForSnapshot(store)
        clock.advance(by: 30)
        try await waitForRequests(transport, count: 3)
        try await waitForRevision(store, 2)
        #expect(store.snapshot?.meta.revision == 2)
        store.stop()
    }

    @Test func unchangedRevisionDoesNotReloadDashboard() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z")))
        let data = try fixture()
        let transport = SequenceTransport([
            .success(TransportResponse(data: data, statusCode: 200)),
            .success(TransportResponse(data: Data("{\"revision\":1}".utf8), statusCode: 200)),
        ])
        let store = DashboardStore(client: try api(transport: transport), clock: clock)
        store.start()
        try await waitForRequests(transport, count: 1)
        try await waitForSnapshot(store)
        clock.advance(by: 30)
        try await waitForRequests(transport, count: 2)
        #expect(await transport.requestCount() == 2)
        store.stop()
    }

    @Test func transitionAndRevalidationReload() async throws {
        let start = try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z"))
        let clock = ManualRefreshClock(now: start)
        // The transition comes before the first revision poll, so only it
        // can ask for the second dashboard.
        let sequence = SequenceTransport([
            .success(
                TransportResponse(
                    data: try dashboardData(revision: 1, transition: "2026-11-10T00:00:10Z"), statusCode: 200)
            ),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let store = DashboardStore(client: try api(transport: sequence), clock: clock)
        store.start()
        try await waitForRequests(sequence, count: 1)
        try await waitForSnapshot(store)
        await waitForSleeper(clock, until: start.addingTimeInterval(10))
        clock.advance(by: 10)
        try await waitForRevision(store, 2)
        #expect(await sequence.requests.map { $0.url?.path } == ["/api/dashboard", "/api/dashboard"])
        #expect(store.source == .network)
        store.stop()

        // The poll at 60 seconds finds the revision unchanged, so only the
        // revalidation due then reads the dashboard again.
        let revalidationClock = ManualRefreshClock(now: start)
        let revalidationTransport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            .success(TransportResponse(data: Data("{\"revision\":1}".utf8), statusCode: 200)),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let revalidationStore = DashboardStore(
            client: try api(transport: revalidationTransport),
            clock: revalidationClock
        )
        revalidationStore.start()
        try await waitForRequests(revalidationTransport, count: 1)
        try await waitForSnapshot(revalidationStore)
        await waitForSleeper(revalidationClock, until: start.addingTimeInterval(30))
        revalidationClock.advance(by: 60)
        try await waitForRevision(revalidationStore, 2)
        #expect(
            await revalidationTransport.requests.map { $0.url?.path }
                == ["/api/dashboard", "/api/dashboard/revision", "/api/dashboard"])
        revalidationStore.stop()
    }

    @Test func stopDoesNotExposeCancellationFailure() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z")))
        let data = try fixture()
        let transport = FixtureTransport(response: TransportResponse(data: data, statusCode: 200))
        let store = DashboardStore(client: try api(transport: transport), clock: clock)
        store.start()
        try await waitForSnapshot(store)
        store.stop()
        #expect(store.phase == .idle)
        clock.advance(by: 120)
        await Task.yield()
        #expect(store.phase == .idle)
    }

    @Test func failedPollKeepsSnapshotAndClearsOnSuccess() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z")))
        let data = try fixture()
        let transport = SequenceTransport([
            .success(TransportResponse(data: data, statusCode: 200)),
            .failure(URLError(.notConnectedToInternet)),
            .success(TransportResponse(data: Data("{\"revision\":1}".utf8), statusCode: 200)),
            .success(TransportResponse(data: data, statusCode: 200)),
        ])
        let store = DashboardStore(client: try api(transport: transport), clock: clock)
        store.start()
        try await waitForRequests(transport, count: 1)
        try await waitForSnapshot(store)
        let snapshot = try #require(store.snapshot)
        clock.advance(by: 30)
        try await waitForRequests(transport, count: 2)
        await waitForPhase(store, .failed(.offline))
        #expect(store.snapshot == snapshot)
        #expect(store.phase == .failed(.offline))
        clock.advance(by: 30)
        try await waitForRequests(transport, count: 4)
        await waitForPhase(store, .idle)
        #expect(store.phase == .idle)
        #expect(store.snapshot == snapshot)
        store.stop()
    }

    // MARK: - Snapshot source

    private let cachedAt = KanoNaviDateCoding.date(from: "2026-11-09T12:00:00Z")

    /// A cache holding the dashboard as an earlier launch saved it.
    private func cacheWithDashboard() async throws -> MemoryResponseCache {
        let cache = MemoryResponseCache()
        await cache.save(
            CachedResponse(body: try fixture(), etag: "W/\"one\"", fetchedAt: try #require(cachedAt)),
            key: "https://api.example.com/api/dashboard?days=7")
        return cache
    }

    private func api(transport: any APITransport, cache: any ResponseCache) throws -> APIClient {
        try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")), transport: transport, cache: cache)
    }

    @Test func noSnapshotHasNoSource() throws {
        let store = DashboardStore(client: try api(transport: SequenceTransport([])))
        #expect(store.source == nil)
    }

    @Test func cachedSnapshotAtLaunchIsMarkedCacheUntilRefreshSucceeds() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z")))
        let transport = GateTransport(response: TransportResponse(data: try fixture(), statusCode: 200))
        let store = DashboardStore(
            client: try api(transport: transport, cache: try await cacheWithDashboard()), clock: clock)
        store.start()
        await Eventually.wait { await transport.started }
        try #require(await transport.started)

        #expect(store.snapshot != nil)
        #expect(store.source == .cache)
        #expect(store.fetchedAt == cachedAt)
        #expect(store.phase == .refreshing)

        await transport.release()
        try await waitForSnapshot(store)
        #expect(store.source == .network)
        #expect(store.fetchedAt == clock.now)
        store.stop()
    }

    @Test func failedRefreshAfterCachedLaunchKeepsCacheSource() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z")))
        let transport = SequenceTransport([.failure(URLError(.notConnectedToInternet))])
        let store = DashboardStore(
            client: try api(transport: transport, cache: try await cacheWithDashboard()), clock: clock)
        store.start()
        await waitForPhase(store, .failed(.offline))

        #expect(store.snapshot != nil)
        #expect(store.source == .cache)
        #expect(store.fetchedAt == cachedAt)
        store.stop()
    }

    @Test func failedRefreshAfterNetworkSnapshotKeepsNetworkSource() async throws {
        let transport = SequenceTransport([
            .success(TransportResponse(data: try fixture(), statusCode: 200)),
            .failure(URLError(.notConnectedToInternet)),
        ])
        let store = DashboardStore(client: try api(transport: transport))
        await store.refresh()
        #expect(store.source == .network)

        await store.refresh()

        #expect(store.phase == .failed(.offline))
        #expect(store.source == .network)
    }

    @Test func notModifiedRefreshIsMarkedNetwork() async throws {
        let transport = SequenceTransport([.success(TransportResponse(data: Data(), statusCode: 304))])
        let store = DashboardStore(
            client: try api(transport: transport, cache: try await cacheWithDashboard()))

        await store.refresh()

        #expect(store.phase == .idle)
        #expect(store.source == .network)
    }
}
