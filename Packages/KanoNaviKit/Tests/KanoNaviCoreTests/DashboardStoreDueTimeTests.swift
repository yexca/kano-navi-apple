import Foundation
import Testing

@testable import KanoNaviCore

/// When the store reads the dashboard again: a change a revision poll found
/// or the stream pushed is read until a read succeeds, and a refresh that
/// brings a due time earlier wakes the loop for it.
@MainActor
struct DashboardStoreDueTimeTests {
    private let start = KanoNaviDateCoding.date(from: "2026-11-10T00:00:00Z")

    private func dashboardData(revision: Int, transition: String? = nil) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "dashboard", withExtension: "json"))
        var object = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var meta = try #require(object["meta"] as? [String: Any])
        meta["revision"] = revision
        object["meta"] = meta
        if let transition {
            var projection = try #require(object["projection"] as? [String: Any])
            projection["nextTransitionAt"] = transition
            object["projection"] = projection
        }
        return try JSONSerialization.data(withJSONObject: object)
    }

    private func revisionData(_ revision: Int) -> Data {
        Data("{\"revision\":\(revision)}".utf8)
    }

    private func api(transport: any APITransport) throws -> APIClient {
        try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: MemoryResponseCache()
        )
    }

    /// Waits until a store task sleeps until `deadline`, so that advancing
    /// the clock to it wakes that task instead of moving its deadline.
    private func waitForSleeper(_ clock: ManualRefreshClock, until deadline: Date) async {
        await Eventually.wait { clock.hasSleeper(until: deadline) }
        #expect(clock.hasSleeper(until: deadline))
    }

    private func waitForRequests(_ transport: SequenceTransport, count: Int) async {
        await Eventually.wait { await transport.requestCount() >= count }
        #expect(await transport.requestCount() >= count)
    }

    private func waitForRevision(_ store: DashboardStore, _ revision: Int) async {
        await Eventually.wait { store.snapshot?.meta.revision == revision && store.phase == .idle }
        #expect(store.snapshot?.meta.revision == revision)
        #expect(store.phase == .idle)
    }

    @Test func aChangeWhoseReadFailedIsReadAtTheNextPoll() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            // 30 s: nothing changed.
            .success(TransportResponse(data: revisionData(1), statusCode: 200)),
            // 60 s: the poll finds revision 2, and its read fails.
            .success(TransportResponse(data: revisionData(2), statusCode: 200)),
            .failure(URLError(.notConnectedToInternet)),
            // 90 s: the poll still finds revision 2, which the snapshot does
            // not show, so it is read again.
            .success(TransportResponse(data: revisionData(2), statusCode: 200)),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let store = DashboardStore(client: try api(transport: transport), clock: clock)

        store.start()
        await waitForRevision(store, 1)
        await waitForSleeper(clock, until: start.addingTimeInterval(30))
        clock.advance(by: 30)
        await waitForSleeper(clock, until: start.addingTimeInterval(60))
        clock.advance(by: 30)
        await waitForRequests(transport, count: 4)
        await Eventually.wait { store.phase == .failed(.offline) }
        #expect(store.phase == .failed(.offline))
        #expect(store.snapshot?.meta.revision == 1)

        // The next revalidation is at 120 s; the poll at 90 s reads it.
        await waitForSleeper(clock, until: start.addingTimeInterval(90))
        clock.advance(by: 30)
        await waitForRevision(store, 2)
        #expect(await transport.requestCount() == 6)
        store.stop()
    }

    @Test func aPushedRevisionIsReadAfterPollsFoundItButCouldNotReadIt() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let server = OutageServer(dashboards: [
            1: try dashboardData(revision: 1),
            2: try dashboardData(revision: 2),
        ])
        let stream = ControlledRevisionStream(steps: [
            .fail(RevisionStreamError.unavailable(retryAfter: nil)),
            .open,
        ])
        let store = DashboardStore(
            client: try api(transport: server), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        await waitForRevision(store, 1)

        // In the polling fallback, every poll finds revision 2 and every
        // read of it fails, until the stream comes back after five minutes.
        await server.publish(revision: 2, dashboardFails: true)
        for seconds in stride(from: 30.0, to: 300, by: 30) {
            await waitForSleeper(clock, until: start.addingTimeInterval(seconds))
            clock.advance(to: start.addingTimeInterval(seconds))
        }
        // The loop's poll and the stream's return are both due at 300 s.
        let comeback = start.addingTimeInterval(300)
        await Eventually.wait { clock.sleeperCount(until: comeback) == 2 }
        #expect(clock.sleeperCount(until: comeback) == 2)
        clock.advance(to: comeback)
        await Eventually.wait { stream.activeStreamCount > 0 }
        #expect(stream.activeStreamCount > 0)
        await waitForSleeper(clock, until: start.addingTimeInterval(330))
        #expect(store.snapshot?.meta.revision == 1)

        // The stream pushes revision 2, which the snapshot does not show.
        await server.publish(revision: 2, dashboardFails: false)
        stream.send(.revision(2))
        await waitForRevision(store, 2)
        store.stop()
    }

    @Test func aPushedChangeWhoseReadFailedIsReadAgainAtThePollInterval() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            // The read of the pushed revision 2 fails.
            .failure(URLError(.notConnectedToInternet)),
            // 30 s later it is read again.
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [.open])
        let store = DashboardStore(
            client: try api(transport: transport), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        await waitForRevision(store, 1)
        await Eventually.wait { stream.activeStreamCount > 0 }
        // With the stream open, the loop polls nothing and sleeps until the
        // revalidation.
        await waitForSleeper(clock, until: start.addingTimeInterval(60))

        stream.send(.revision(2))
        await waitForRequests(transport, count: 2)
        await Eventually.wait { store.phase == .failed(.offline) }
        #expect(store.snapshot?.meta.revision == 1)

        await waitForSleeper(clock, until: start.addingTimeInterval(30))
        clock.advance(by: 30)
        await waitForRevision(store, 2)
        #expect(await transport.requestCount() == 3)
        store.stop()
    }

    @Test func aPushedChangeReadBeforeItsRetryIsNotReadAgain() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            // The read of the pushed revision 2 fails.
            .failure(URLError(.notConnectedToInternet)),
            // The pushed revision 3 is read before the retry is due.
            .success(TransportResponse(data: try dashboardData(revision: 3), statusCode: 200)),
            .success(TransportResponse(data: try dashboardData(revision: 3), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [.open])
        let store = DashboardStore(
            client: try api(transport: transport), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        await waitForRevision(store, 1)
        await Eventually.wait { stream.activeStreamCount > 0 }
        await waitForSleeper(clock, until: start.addingTimeInterval(60))
        stream.send(.revision(2))
        await waitForRequests(transport, count: 2)
        await Eventually.wait { store.phase == .failed(.offline) }
        await waitForSleeper(clock, until: start.addingTimeInterval(30))
        stream.send(.revision(3))
        await waitForRevision(store, 3)

        clock.advance(by: 30)
        await waitForSleeper(clock, until: start.addingTimeInterval(60))
        #expect(await transport.requestCount() == 3)
        store.stop()
    }

    @Test func aFailedReadWithoutAKnownChangeWaitsForTheRevalidation() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            // The revalidation at 60 s fails; nothing is known to have
            // changed.
            .failure(URLError(.notConnectedToInternet)),
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [.open])
        let store = DashboardStore(
            client: try api(transport: transport), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        await waitForRevision(store, 1)
        await Eventually.wait { stream.activeStreamCount > 0 }
        await waitForSleeper(clock, until: start.addingTimeInterval(60))
        clock.advance(by: 60)
        await waitForRequests(transport, count: 2)
        await Eventually.wait { store.phase == .failed(.offline) }

        await waitForSleeper(clock, until: start.addingTimeInterval(120))
        #expect(clock.hasSleeper(until: start.addingTimeInterval(90)) == false)
        #expect(await transport.requestCount() == 2)
        store.stop()
    }

    @Test func aFailedReadAfterThePushedChangeWasReadWaitsForTheRevalidation() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            // The pushed revision 2 is read.
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
            // The revalidation at 60 s fails; the pushed change is on screen.
            .failure(URLError(.notConnectedToInternet)),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [.open])
        let store = DashboardStore(
            client: try api(transport: transport), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        await waitForRevision(store, 1)
        await Eventually.wait { stream.activeStreamCount > 0 }
        stream.send(.revision(2))
        await waitForRevision(store, 2)
        await waitForSleeper(clock, until: start.addingTimeInterval(60))
        clock.advance(by: 60)
        await waitForRequests(transport, count: 3)
        await Eventually.wait { store.phase == .failed(.offline) }

        await waitForSleeper(clock, until: start.addingTimeInterval(120))
        #expect(clock.hasSleeper(until: start.addingTimeInterval(90)) == false)
        #expect(await transport.requestCount() == 3)
        store.stop()
    }

    @Test func aRefreshThatBringsTheTransitionEarlierWakesTheLoop() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            // The fixture's transition is an hour away.
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            // A pull to refresh: the transition is 10 s away.
            .success(
                TransportResponse(
                    data: try dashboardData(revision: 1, transition: "2026-11-10T00:00:10Z"), statusCode: 200)
            ),
            // The transition reload.
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [.open])
        let store = DashboardStore(
            client: try api(transport: transport), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        await waitForRevision(store, 1)
        // With the stream open, the loop sleeps until the revalidation.
        await waitForSleeper(clock, until: start.addingTimeInterval(60))

        await store.refresh()

        await waitForSleeper(clock, until: start.addingTimeInterval(10))
        clock.advance(by: 10)
        await waitForRequests(transport, count: 3)
        #expect(await transport.requestCount() == 3)
        store.stop()
    }

    @Test func aPushedRevisionThatBringsTheTransitionEarlierWakesTheLoop() async throws {
        let start = try #require(start)
        let clock = ManualRefreshClock(now: start)
        let transport = SequenceTransport([
            .success(TransportResponse(data: try dashboardData(revision: 1), statusCode: 200)),
            .success(
                TransportResponse(
                    data: try dashboardData(revision: 2, transition: "2026-11-10T00:00:10Z"), statusCode: 200)
            ),
            .success(TransportResponse(data: try dashboardData(revision: 2), statusCode: 200)),
        ])
        let stream = ControlledRevisionStream(steps: [.open])
        let store = DashboardStore(
            client: try api(transport: transport), clock: clock, stream: stream, pushJitter: { 0 })

        store.start()
        await waitForRevision(store, 1)
        await Eventually.wait { stream.activeStreamCount > 0 }
        await waitForSleeper(clock, until: start.addingTimeInterval(60))

        stream.send(.revision(2))
        await waitForRevision(store, 2)

        await waitForSleeper(clock, until: start.addingTimeInterval(10))
        clock.advance(by: 10)
        await waitForRequests(transport, count: 3)
        #expect(await transport.requestCount() == 3)
        store.stop()
    }
}

/// Answers revision polls with the revision it last published, and dashboard
/// reads with that revision's dashboard or, during an outage, a failure.
private actor OutageServer: APITransport {
    private let dashboards: [Int: Data]
    private var revision = 1
    private var dashboardFails = false

    init(dashboards: [Int: Data]) {
        self.dashboards = dashboards
    }

    func publish(revision: Int, dashboardFails: Bool) {
        self.revision = revision
        self.dashboardFails = dashboardFails
    }

    func send(_ request: URLRequest) async throws -> TransportResponse {
        if request.url?.path == "/api/dashboard/revision" {
            return TransportResponse(data: Data("{\"revision\":\(revision)}".utf8), statusCode: 200)
        }
        if dashboardFails {
            throw URLError(.notConnectedToInternet)
        }
        return TransportResponse(data: dashboards[revision] ?? Data(), statusCode: 200)
    }
}
