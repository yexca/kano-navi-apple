import Foundation
import Testing

@testable import KanoNaviCore

@MainActor
struct DashboardStoreStreamTests {
    private func fixture() throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "dashboard", withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func dashboardData(revision: Int) throws -> Data {
        var object = try #require(JSONSerialization.jsonObject(with: fixture()) as? [String: Any])
        var meta = try #require(object["meta"] as? [String: Any])
        meta["revision"] = revision
        object["meta"] = meta
        return try JSONSerialization.data(withJSONObject: object)
    }

    private func api(transport: any APITransport) throws -> APIClient {
        try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: MemoryResponseCache()
        )
    }

    /// Lets the store's tasks run for a few turns, before checking that
    /// something did not happen.
    private func pause() async {
        await Task.yield()
        try? await Task.sleep(for: .milliseconds(1))
    }

    private func waitForSnapshot(_ store: DashboardStore) async throws {
        let settled = await Eventually.wait { store.snapshot != nil && store.phase == .idle }
        try #require(settled, "No snapshot with an idle phase; the phase is \(store.phase)")
    }

    private func waitForRevision(_ store: DashboardStore, _ revision: Int) async {
        await Eventually.wait { store.snapshot?.meta.revision == revision && store.phase == .idle }
        #expect(store.snapshot?.meta.revision == revision)
    }

    private func waitForActiveStream(_ stream: ControlledRevisionStream) async {
        await Eventually.wait { stream.activeStreamCount > 0 }
        #expect(stream.activeStreamCount > 0)
    }

    private func waitForConnectCount(_ stream: ControlledRevisionStream, atLeast expected: Int) async {
        await Eventually.wait { stream.connectCount >= expected }
        #expect(stream.connectCount >= expected)
    }

    /// Waits until a store task sleeps until `deadline`, so that advancing
    /// the clock past it wakes that task instead of moving its deadline.
    private func waitForSleeper(_ clock: ManualRefreshClock, until deadline: Date) async {
        await Eventually.wait { clock.hasSleeper(until: deadline) }
        #expect(clock.hasSleeper(until: deadline))
    }

    private func waitForRequests(_ transport: SequenceTransport, count: Int) async {
        await Eventually.wait { await transport.requestCount() >= count }
        #expect(await transport.requestCount() >= count)
    }

    @Test func pushedRevisionReloadsAfterJitterAndSuppressesRevisionPolling() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z"))
        )
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [.open])
        let store = DashboardStore(
            client: try api(transport: transport),
            clock: clock,
            stream: stream,
            pushJitter: { 2.0 }
        )

        store.start()
        try await waitForSnapshot(store)
        await waitForActiveStream(stream)

        // Initial matching revision on connect must not trigger a second fetch.
        stream.send(.revision(1))
        for _ in 0..<20 { await pause() }
        clock.advance(by: 30)
        for _ in 0..<20 { await pause() }
        #expect(await transport.requestCount() == 1)

        // Pushed revision 2 waits for the 2-second jitter, then reloads the snapshot.
        stream.send(.revision(2))
        for _ in 0..<20 { await pause() }
        #expect(await transport.requestCount() == 1)

        await waitForSleeper(clock, until: clock.now.addingTimeInterval(2))
        clock.advance(by: 2)
        await waitForRequests(transport, count: 2)
        await waitForRevision(store, 2)
        store.stop()
    }

    @Test func threeConsecutiveStreamFailuresFallBackToPollingThenRecover() async throws {
        let start = try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z"))
        let clock = ManualRefreshClock(now: start)
        let server = RevisionServer(
            dashboards: [
                1: try dashboardData(revision: 1),
                2: try dashboardData(revision: 2),
                3: try dashboardData(revision: 3),
            ]
        )
        let stream = ControlledRevisionStream(steps: [
            .fail(RevisionStreamError.disconnected),
            .fail(RevisionStreamError.disconnected),
            .fail(RevisionStreamError.disconnected),
            .open,
        ])
        let store = DashboardStore(
            client: try api(transport: server),
            clock: clock,
            stream: stream,
            pushJitter: { 0 }
        )

        store.start()
        try await waitForSnapshot(store)

        // The first two failures each wait out the 5-second retry delay.
        await waitForSleeper(clock, until: start.addingTimeInterval(5))
        clock.advance(by: 5)
        await waitForSleeper(clock, until: start.addingTimeInterval(10))
        clock.advance(by: 5)

        // The third failure enters fallback: a revision poll in 30 seconds,
        // and no stream for 300 seconds.
        let fallbackStart = start.addingTimeInterval(10)
        await waitForSleeper(clock, until: fallbackStart.addingTimeInterval(30))
        await waitForSleeper(clock, until: fallbackStart.addingTimeInterval(300))
        #expect(stream.connectCount == 3)

        await server.publish(revision: 2)
        clock.advance(by: 30)
        await waitForRevision(store, 2)

        // After the cooldown the stream reconnects, and a pushed revision
        // reloads the snapshot while the clock stands still.
        await waitForSleeper(clock, until: start.addingTimeInterval(60))
        clock.advance(to: fallbackStart.addingTimeInterval(300))
        await waitForConnectCount(stream, atLeast: 4)
        await waitForActiveStream(stream)
        await waitForSleeper(clock, until: fallbackStart.addingTimeInterval(330))

        await server.publish(revision: 3)
        stream.send(.revision(3))
        await waitForRevision(store, 3)
        store.stop()
    }

    @Test func unavailableStreamImmediatelyEntersPollingFallbackAndStopCancelsStream() async throws {
        let clock = ManualRefreshClock(
            now: try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z"))
        )
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            .success(TransportResponse(data: Data("{\"revision\":2}".utf8), statusCode: 200)),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [
            .fail(RevisionStreamError.unavailable(retryAfter: 600)),
            .open,
        ])
        let store = DashboardStore(
            client: try api(transport: transport),
            clock: clock,
            stream: stream,
            pushJitter: { 0 }
        )

        store.start()
        try await waitForSnapshot(store)
        await waitForConnectCount(stream, atLeast: 1)
        await waitForSleeper(clock, until: clock.now.addingTimeInterval(30))

        #expect(stream.connectCount == 1)
        clock.advance(by: 30)
        await waitForRevision(store, 2)

        store.stop()
        #expect(store.phase == .idle)
    }

    @Test func aRetryAfterLongerThanTheFallbackKeepsTheStreamClosedThatLong() async throws {
        let start = try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z"))
        let clock = ManualRefreshClock(now: start)
        let server = RevisionServer(dashboards: [1: try dashboardData(revision: 1)])
        let stream = ControlledRevisionStream(steps: [
            .fail(RevisionStreamError.unavailable(retryAfter: 600)),
            .open,
        ])
        let store = DashboardStore(
            client: try api(transport: server), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        try await waitForSnapshot(store)
        await waitForConnectCount(stream, atLeast: 1)

        // The stream waits out the server's 600 seconds, not the usual 300.
        await waitForSleeper(clock, until: start.addingTimeInterval(600))
        #expect(clock.hasSleeper(until: start.addingTimeInterval(300)) == false)
        #expect(stream.connectCount == 1)

        clock.advance(to: start.addingTimeInterval(600))
        await waitForConnectCount(stream, atLeast: 2)
        store.stop()
    }

    @Test func aStreamRetryIsNeverShorterThanATenthOfASecond() async throws {
        let start = try #require(KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z"))
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200))
        ])
        let stream = ControlledRevisionStream(steps: [.open, .open])
        let store = DashboardStore(
            client: try api(transport: transport), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        try await waitForSnapshot(store)
        await waitForActiveStream(stream)

        // The server asks for a 10-millisecond retry, then the stream ends.
        stream.send(.retry(milliseconds: 10))
        stream.dropCurrent(error: nil)

        await waitForSleeper(clock, until: start.addingTimeInterval(0.1))
        #expect(stream.connectCount == 1)
        clock.advance(by: 0.1)
        await waitForConnectCount(stream, atLeast: 2)
        store.stop()
    }
}

/// Answers dashboard and revision reads with the revision it last published,
/// so a read sees the server's current state whichever store task sends it.
private actor RevisionServer: APITransport {
    private let dashboards: [Int: Data]
    private var revision = 1

    init(dashboards: [Int: Data]) {
        self.dashboards = dashboards
    }

    func publish(revision: Int) {
        self.revision = revision
    }

    func send(_ request: URLRequest) async throws -> TransportResponse {
        if request.url?.path == "/api/dashboard/revision" {
            return TransportResponse(data: Data("{\"revision\":\(revision)}".utf8), statusCode: 200)
        }
        return TransportResponse(data: dashboards[revision] ?? Data(), statusCode: 200)
    }
}
