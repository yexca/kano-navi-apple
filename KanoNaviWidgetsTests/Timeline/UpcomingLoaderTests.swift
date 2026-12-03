import Foundation
import KanoNaviCore
import Testing

struct UpcomingLoaderTests {
    private let baseURL = URL(string: "https://api.example.com")

    private func loader(_ transport: StubTransport, cache: any ResponseCache) throws -> UpcomingLoader {
        UpcomingLoader(
            client: try APIClient(baseURL: try #require(baseURL), transport: transport, cache: cache))
    }

    private func page() throws -> TransportResponse {
        TransportResponse(data: try CalendarFixture.page(WeekFixture.records), statusCode: 200)
    }

    @Test func freshReadIsNotStale() async throws {
        let loader = try loader(StubTransport([.success(try page())]), cache: MemoryResponseCache())
        let result = try #require(await loader.load(now: CalendarFixture.now))
        #expect(result.isStale == false)
        #expect(result.events.count == WeekFixture.records.count)
    }

    @Test func failedReadShowsTheCachedResultMarkedStale() async throws {
        let cache = MemoryResponseCache()
        let firstReadAt = Date.now
        _ = try await loader(StubTransport([.success(try page())]), cache: cache)
            .load(now: CalendarFixture.now)
        let secondReadAt = Date.now

        let offline = try loader(StubTransport([.failure(URLError(.notConnectedToInternet))]), cache: cache)
        let result = try #require(await offline.load(now: CalendarFixture.now))

        #expect(result.isStale)
        #expect(result.events.count == WeekFixture.records.count)
        let fetchedAt = try #require(result.fetchedAt)
        #expect(fetchedAt >= firstReadAt)
        #expect(fetchedAt <= secondReadAt)
    }

    @Test func failedReadWithoutCacheHasNoResult() async throws {
        let loader = try loader(StubTransport([.failure(URLError(.timedOut))]), cache: MemoryResponseCache())
        #expect(await loader.load(now: CalendarFixture.now) == nil)
    }

    @Test func staleScheduleKeepsItsReadTime() async throws {
        let cache = MemoryResponseCache()
        _ = try await loader(StubTransport([.success(try page())]), cache: cache)
            .load(now: CalendarFixture.now)
        let result = try #require(
            await loader(StubTransport([]), cache: cache).load(now: CalendarFixture.now))
        let schedule = WidgetSchedule(
            result: result, language: .en, interfaceLocale: Locale(identifier: "en_US"))
        #expect(schedule.isStale)
        #expect(schedule.fetchedAt == result.fetchedAt)
    }

    /// A directory of its own for the kind of cache the extension uses.
    private func cacheDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
    }

    @Test func failedReadTheDayAfterShowsTheDaysLeftMarkedStale() async throws {
        let directory = cacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = FileResponseCache(directory: directory)
        _ = try #require(
            await loader(StubTransport([.success(try page())]), cache: cache).load(now: CalendarFixture.now))
        let offline = try loader(StubTransport([]), cache: cache)
        let cachedAt = try #require(
            await offline.client.cachedFetchedAt(
                CalendarRequest(
                    from: CalendarFixture.today.addingDays(-6), to: CalendarFixture.today.addingDays(13))))

        // 00:01 JST on the 11th, still the 10th in UTC and further west.
        let now = CalendarFixture.date("2026-11-10T15:01:00Z")
        let result = try #require(await offline.load(now: now))

        #expect(result.isStale)
        #expect(result.fetchedAt == cachedAt)
        // The days from the 5th are still read, for what is in progress; the
        // range cached on the 10th holds every entry of the fixture.
        #expect(
            result.events.map(\.id) == ["later", "sale", "live", "done", "members", "cancelled", "release"])
        #expect(
            result.calendarEntries.map(\.startsOn.rawValue) == [
                "2026-11-10", "2026-11-09", "2026-11-12", "2026-11-10", "2026-11-10", "2026-11-11",
                "2026-11-11", "2026-11-13",
            ])
        #expect(result.nextTransitionAt == CalendarFixture.date("2026-11-11T11:00:00Z"))
    }

    @Test func failedReadAfterTheCachedRangeEndsHasNoResult() async throws {
        let directory = cacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = FileResponseCache(directory: directory)
        _ = try #require(
            await loader(StubTransport([.success(try page())]), cache: cache).load(now: CalendarFixture.now))

        // Read on the 10th, the range runs from the 4th to the 23rd. A
        // cached range stands in while it still holds yesterday, until the
        // 24th ends in Japan, although its first days would still cover the
        // six days before a later today.
        let offline = try loader(StubTransport([]), cache: cache)
        let lastDay = try #require(
            await offline.load(now: CalendarFixture.date("2026-11-24T14:59:00Z")))

        #expect(lastDay.isStale)
        #expect(await offline.load(now: CalendarFixture.date("2026-11-24T15:00:00Z")) == nil)
    }
}
