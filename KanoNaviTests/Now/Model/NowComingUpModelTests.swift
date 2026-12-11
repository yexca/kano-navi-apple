import Foundation
import KanoNaviCore
import Observation
import Synchronization
import Testing

@testable import KanoNavi

/// A load held at a gate would hang a regressed test; the limit ends it.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NowComingUpModelTests {
    private let today = JapanDate(year: 2026, month: 11, day: 10)
    private let fetchedAt = Date(timeIntervalSince1970: 1_794_000_000)

    private func result(_ ids: [String], isFromCache: Bool = false) throws -> CalendarReadResult {
        var fixture = DashboardFixture()
        fixture.events = ids.map {
            DashboardFixture.event(id: $0, startsOn: "2026-11-11", startsAt: "2026-11-11T12:00:00Z")
        }
        let page = CalendarPage(
            events: try fixture.dashboard().events, total: ids.count, page: 1, hasNext: false, revision: 1)
        return CalendarReadResult(page: page, isFromCache: isFromCache, fetchedAt: fetchedAt)
    }

    private func model(
        _ stub: StubCalendarLoader, cached: CalendarReadResult? = nil
    ) -> NowComingUpModel {
        NowComingUpModel(
            loader: { day in try await stub.load(day) }, cacheReader: { _ in cached },
            today: { [today] in today })
    }

    @Test func readsTheRangeFromTodayInJapan() async throws {
        let stub = StubCalendarLoader([.success(try result(["next"]))])
        let model = model(stub)

        await model.reload()

        #expect(await stub.requests == [today])
        #expect(model.events?.map(\.id) == ["next"])
        #expect(model.notice == nil)
    }

    @Test func cachedRangeIsShownWhileTheFirstReadRuns() async throws {
        let gate = LoadGate()
        let fresh = try result(["fresh"])
        let cached = try result(["cached"], isFromCache: true)
        let model = NowComingUpModel(
            loader: { _ in
                await gate.enter()
                return fresh
            },
            cacheReader: { _ in cached },
            today: { [today] in today })

        let load = Task { await model.reload() }
        try #require(await Eventually.wait { await gate.entries > 0 })

        #expect(model.events?.map(\.id) == ["cached"])
        #expect(model.notice == nil)

        await gate.open()
        await load.value

        #expect(model.events?.map(\.id) == ["fresh"])
    }

    @Test func rangeReadBeforeTheModelIsCreatedIsThereAtOnce() throws {
        let model = NowComingUpModel(
            loader: { _ in throw APIError.offline }, cached: try result(["cached"], isFromCache: true),
            today: { [today] in today })

        #expect(model.events?.map(\.id) == ["cached"])
        #expect(model.notice == nil)
    }

    @Test func reloadWithTheSameEventsPublishesNothing() async throws {
        let model = model(StubCalendarLoader([.success(try result(["next"]))]))
        await model.reload()
        let tracked = ObservationFlag()
        withObservationTracking {
            _ = model.result
            _ = model.failure
            _ = model.hasLoaded
        } onChange: {
            tracked.set()
        }

        await model.reload()

        #expect(tracked.isSet == false)
        #expect(model.events?.map(\.id) == ["next"])
    }

    @Test func freshReadReplacesTheCachedRangeEvenWithTheSameEvents() throws {
        let cached = try result(["next"], isFromCache: true)
        let fresh = try result(["next"])

        #expect(NowComingUpModel.changes(cached, to: fresh))
        #expect(NowComingUpModel.changes(fresh, to: fresh) == false)
        #expect(NowComingUpModel.changes(fresh, to: try result(["other"])))
    }

    @Test func cachedFallbackIsMarkedWithItsFetchTime() async throws {
        let stub = StubCalendarLoader([.success(try result(["cached"], isFromCache: true))])
        let model = model(stub)

        await model.reload()

        #expect(model.events?.map(\.id) == ["cached"])
        #expect(model.notice == .saved(fetchedAt: fetchedAt))
    }

    @Test func failedFirstReadWithNothingCachedSaysSo() async {
        let model = model(StubCalendarLoader([.failure(.offline)]))

        await model.reload()

        #expect(model.events == nil)
        #expect(model.notice == .loadFailed)
    }

    @Test func failedReloadKeepsTheLastGoodRangeUntilASuccess() async throws {
        let stub = StubCalendarLoader([
            .success(try result(["first"])), .failure(.offline), .success(try result(["second"])),
        ])
        let model = model(stub)

        await model.reload()
        await model.reload()

        #expect(model.events?.map(\.id) == ["first"])
        #expect(model.notice == .updateFailed)

        await model.reload()

        #expect(model.events?.map(\.id) == ["second"])
        #expect(model.notice == nil)
    }

    @Test func reloadsWhileOneRunsShareItsRequest() async throws {
        let gate = LoadGate()
        let fresh = try result(["fresh"])
        let model = NowComingUpModel(
            loader: { _ in
                await gate.enter()
                return fresh
            },
            today: { [today] in today })

        let first = Task { await model.reload() }
        try #require(await Eventually.wait { model.isLoading })
        let second = Task { await model.reload() }
        await gate.open()
        await first.value
        await second.value

        #expect(await gate.entries == 1)
        #expect(model.events?.map(\.id) == ["fresh"])
        #expect(model.isLoading == false)
    }

    // MARK: - Cancelled reads

    @Test(arguments: ReadCancellation.allCases)
    func aCancelledReloadKeepsTheRangeAndIsNoFailure(_ cancellation: ReadCancellation) async throws {
        let stub = StubCalendarLoader([.success(try result(["first"]))])
        let cancelled = ObservationFlag()
        let error = cancellation.error
        let model = NowComingUpModel(
            loader: { day in
                if cancelled.isSet { throw error }
                return try await stub.load(day)
            },
            today: { [today] in today })
        await model.reload()
        cancelled.set()

        await model.reload()

        #expect(model.events?.map(\.id) == ["first"])
        #expect(model.failure == nil)
        #expect(model.notice == nil)
        #expect(model.isLoading == false)
    }

    @Test(arguments: ReadCancellation.allCases)
    func aCancelledFirstReadLeavesTheCachedRangeUnmarked(_ cancellation: ReadCancellation) async throws {
        let error = cancellation.error
        let cached = try result(["cached"], isFromCache: true)
        let model = NowComingUpModel(
            loader: { _ in throw error }, cacheReader: { _ in cached }, today: { [today] in today })

        await model.reload()

        #expect(model.events?.map(\.id) == ["cached"])
        #expect(model.failure == nil)
        #expect(model.hasLoaded == false)
        #expect(model.notice == nil)
    }

    // MARK: - The app's calendar reader and cache

    /// Answers calendar reads with the events, or fails as offline without.
    private func calendar(
        _ ids: [(id: String, startsOn: String)]?, cache: FileResponseCache
    ) throws -> CalendarReader {
        let body = try ids.map { ids in
            try JSONSerialization.data(withJSONObject: [
                "events": ids.map { DashboardFixture.event(id: $0.id, startsOn: $0.startsOn) },
                "total": ids.count, "page": 1, "pageSize": 100, "totalPages": 1, "hasNext": false,
                "revision": 1,
            ])
        }
        return CalendarReader(
            client: try APIClient(
                baseURL: try #require(URL(string: "https://api.example.com")),
                transport: ClosureTransport { _ in
                    guard let body else { throw URLError(.notConnectedToInternet) }
                    return TransportResponse(data: body, statusCode: 200)
                },
                cache: cache))
    }

    private func cacheDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
    }

    private let cachedEntries = [
        (id: "yesterday", startsOn: "2026-11-10"), (id: "today", startsOn: "2026-11-11"),
        (id: "last-day", startsOn: "2026-11-23"),
    ]

    @Test func launchTheDayAfterShowsTheDaysLeftOnTheFirstFrame() async throws {
        let directory = cacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = FileResponseCache(directory: directory)
        let before = NowComingUpModel(
            calendar: try calendar(cachedEntries, cache: cache), today: { [today] in today })
        await before.reload()
        try #require(before.events?.count == 3)
        let offline = try calendar(nil, cache: cache)
        let cachedAt = try #require(
            await offline.client.cachedFetchedAt(CalendarRequest(from: today, to: today.addingDays(13))))

        let tomorrow = today.addingDays(1)
        let model = NowComingUpModel(calendar: offline, today: { tomorrow })

        #expect(model.events?.map(\.id) == ["today", "last-day"])
        #expect(model.result?.isFromCache == true)
        #expect(model.notice == nil)

        await model.reload()

        #expect(model.events?.map(\.id) == ["today", "last-day"])
        #expect(model.failure == nil)
        #expect(model.notice == .saved(fetchedAt: cachedAt))
    }

    @Test func freshReadReplacesTheDaysLeftOfAnEarlierRange() async throws {
        let directory = cacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = FileResponseCache(directory: directory)
        await NowComingUpModel(
            calendar: try calendar(cachedEntries, cache: cache), today: { [today] in today }
        ).reload()
        let tomorrow = today.addingDays(1)
        let model = NowComingUpModel(
            calendar: try calendar([("fresh", "2026-11-12")], cache: cache), today: { tomorrow })
        try #require(model.events?.map(\.id) == ["today", "last-day"])

        await model.reload()

        #expect(model.events?.map(\.id) == ["fresh"])
        #expect(model.notice == nil)
    }

    @Test func offlineMidnightKeepsTheDaysLeftOnScreen() async throws {
        let directory = cacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = FileResponseCache(directory: directory)
        await NowComingUpModel(
            calendar: try calendar(cachedEntries, cache: cache), today: { [today] in today }
        ).reload()
        var day = today
        let model = NowComingUpModel(calendar: try calendar(nil, cache: cache), today: { day })
        await model.reload()
        try #require(model.events?.map(\.id) == ["yesterday", "today", "last-day"])

        day = today.addingDays(1)
        await model.reload()

        #expect(model.events?.map(\.id) == ["today", "last-day"])
        #expect(model.failure == nil)
    }
}

/// Answers calendar reads in order, repeating the last answer, and records
/// the Japan date each read starts on.
actor StubCalendarLoader {
    private var responses: [Result<CalendarReadResult, APIError>]
    private(set) var requests: [JapanDate] = []

    init(_ responses: [Result<CalendarReadResult, APIError>]) {
        self.responses = responses
    }

    func load(_ today: JapanDate) throws -> CalendarReadResult {
        requests.append(today)
        guard let next = responses.first else { throw APIError.offline }
        if responses.count > 1 {
            responses.removeFirst()
        }
        return try next.get()
    }
}

/// Set once from an observation's change handler, on any thread.
nonisolated final class ObservationFlag: Sendable {
    private let value = Mutex(false)
    func set() { value.withLock { $0 = true } }
    var isSet: Bool { value.withLock { $0 } }
}
