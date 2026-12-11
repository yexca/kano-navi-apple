import Foundation
import Testing

@testable import KanoNaviCore

/// A range that starts today moves at Japan midnight, so the copy cached the
/// day before stands in for it while the service cannot be read.
struct CalendarReaderEarlierRangeTests {
    private let baseURL = "https://api.example.com"
    /// The day the cached range starts on.
    private let cachedDay = JapanDate(year: 2026, month: 11, day: 10)
    private let fetchedAt = Date(timeIntervalSince1970: 1_794_300_000)
    private let cache = MemoryResponseCache()

    /// Every way to read a range without the service.
    enum Read: CaseIterable, Sendable {
        case readResult, widgetRange, cachedResult, cachedResultImmediately
    }

    /// What a read shows, in the terms every way shares.
    private struct Shown: Equatable {
        var ids: [String]
        var isFromCache: Bool
        var fetchedAt: Date?
    }

    private func reader(
        _ responses: [Result<TransportResponse, Error>] = [], server: String? = nil
    ) throws -> CalendarReader {
        CalendarReader(
            client: try APIClient(
                baseURL: try #require(URL(string: server ?? baseURL)),
                transport: SequenceTransport(responses), cache: cache))
    }

    /// The 14 days from `today`, or `nil` when the read fails or has nothing.
    private func show(_ read: Read, today: JapanDate, with reader: CalendarReader) async -> Shown? {
        let to = today.addingDays(13)
        let result: CalendarReadResult?
        switch read {
        case .readResult:
            result = try? await reader.readResult(from: today, to: to)
        case .widgetRange:
            return (try? await reader.widgetRange(today: today, now: fetchedAt)).map {
                Shown(ids: $0.events.map(\.id), isFromCache: $0.isStale, fetchedAt: $0.fetchedAt)
            }
        case .cachedResult:
            result = await reader.cachedResult(from: today, to: to)
        case .cachedResultImmediately:
            result = reader.cachedResultImmediately(from: today, to: to)
        }
        return result.map {
            Shown(ids: $0.page.events.map(\.id), isFromCache: $0.isFromCache, fetchedAt: $0.fetchedAt)
        }
    }

    private func event(
        _ id: String, on day: String, at startsAt: String? = nil, endsOn: String? = nil,
        type: String = "stream", state: String = "upcoming"
    ) -> [String: Any] {
        [
            "id": id,
            "source": "synthetic",
            "title": id,
            "startsOn": day,
            "startsAt": startsAt as Any,
            "endsOn": endsOn as Any,
            "eventType": type,
            "view": [
                "state": state,
                "typeCode": type,
                "activityContext": "",
                "isWork": false,
                "calendarEntries": [
                    ["startsOn": day, "startsAt": startsAt as Any, "timePrecision": "exact"]
                ],
            ],
        ]
    }

    /// One event on each of the 14 days from `day`, named after its date.
    private func dailyEvents(from day: JapanDate) -> [[String: Any]] {
        (0..<14).map { offset in
            let date = day.addingDays(offset).rawValue
            return event(date, on: date)
        }
    }

    private func body(
        _ events: [[String: Any]], hasNext: Bool = false, images: [[String: Any]] = [],
        dayCounts: [String: Int] = [:]
    ) throws -> Data {
        try JSONSerialization.data(withJSONObject: [
            "events": events,
            "scheduleImages": images,
            "adjacent": ["previous": "2026-11-09", "next": "2026-11-24"],
            "dayCounts": dayCounts,
            "total": events.count,
            "page": 1,
            "pageSize": 100,
            "totalPages": hasNext ? 2 : 1,
            "hasNext": hasNext,
            "revision": 7,
        ])
    }

    /// Caches the pages of a range as an earlier read of it would have.
    private func seed(
        _ pages: [Data], from: JapanDate, to: JapanDate? = nil, fetchedAt: [Date]? = nil
    ) async {
        let to = to ?? from.addingDays(13)
        for (index, page) in pages.enumerated() {
            await cache.save(
                CachedResponse(body: page, etag: nil, fetchedAt: fetchedAt?[index] ?? self.fetchedAt),
                key: key(from: from, to: to, page: index + 1))
        }
    }

    private func key(from: JapanDate, to: JapanDate, page: Int) -> String {
        "\(baseURL)/api/calendar?from=\(from.rawValue)&to=\(to.rawValue)&page=\(page)&pageSize=100"
    }

    @Test(arguments: Read.allCases)
    func theDayAfterShowsTheDaysLeftAsASavedCopy(_ read: Read) async throws {
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)

        let shown = await show(read, today: cachedDay.addingDays(1), with: try reader())

        let left = (1..<14).map { cachedDay.addingDays($0).rawValue }
        #expect(shown == Shown(ids: left, isFromCache: true, fetchedAt: fetchedAt))
    }

    @Test(arguments: Read.allCases, [2, 7, 13])
    func severalDaysAfterShowsTheDaysLeft(_ read: Read, daysAfter: Int) async throws {
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)

        let shown = await show(read, today: cachedDay.addingDays(daysAfter), with: try reader())

        let left = (daysAfter..<14).map { cachedDay.addingDays($0).rawValue }
        #expect(shown == Shown(ids: left, isFromCache: true, fetchedAt: fetchedAt))
    }

    @Test(arguments: Read.allCases)
    func aCachedRangeWithNoDayLeftIsNotShown(_ read: Read) async throws {
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)

        #expect(await show(read, today: cachedDay.addingDays(14), with: try reader()) == nil)
    }

    @Test(arguments: Read.allCases)
    func aCachedRangeThatStartsLaterIsNotShown(_ read: Read) async throws {
        // It would leave today out and look like nothing is on.
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)

        #expect(await show(read, today: cachedDay.addingDays(-1), with: try reader()) == nil)
    }

    @Test func aFailedReadWithNoDayLeftThrowsTheServicesError() async throws {
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)
        let reader = try reader()

        await #expect(throws: APIError.offline) {
            try await reader.readResult(from: cachedDay.addingDays(14), to: cachedDay.addingDays(27))
        }
        await #expect(throws: APIError.offline) {
            try await reader.widgetRange(today: cachedDay.addingDays(14))
        }
    }

    /// A range that also reads days before the one it needs, for entries
    /// still in progress, as the widget reads the six days before today.
    @Test func anEarlierRangeStandsInOnlyWhileItHoldsTheDayNeeded() async throws {
        let firstDay = cachedDay.addingDays(-6)
        await seed([try body(dailyEvents(from: cachedDay))], from: firstDay, to: cachedDay.addingDays(13))
        let reader = try reader()
        func read(today: JapanDate) async -> [String]? {
            try? await reader.readResult(
                from: today.addingDays(-6), to: today.addingDays(13), needing: today.addingDays(-1)
            ).page.events.map(\.id)
        }

        // On the 24th the cached range still holds yesterday, the 23rd.
        let lastDay = cachedDay.addingDays(14)
        #expect(await read(today: lastDay) == (8..<14).map { cachedDay.addingDays($0).rawValue })
        // On the 25th it does not, although it still holds the 19th, the
        // range's first day.
        #expect(await read(today: lastDay.addingDays(1)) == nil)
    }

    @Test(arguments: Read.allCases)
    func entriesFollowTheServicesRangeRule(_ read: Read) async throws {
        await seed(
            [
                try body([
                    event("sale-closed", on: "2026-11-09", endsOn: "2026-11-10", type: "sale"),
                    event("yesterday", on: "2026-11-10", at: "2026-11-10T14:59:00Z"),
                    event("ongoing-since-yesterday", on: "2026-11-10", state: "ongoing"),
                    event("not-a-sale", on: "2026-11-10", endsOn: "2026-11-12", type: "event"),
                    event("sale-closing-later", on: "2026-11-10", endsOn: "2026-12-01", type: "sale"),
                    event("sale-closing", on: "2026-11-10", endsOn: "2026-11-12", type: "sale"),
                    event("sale-closing-today", on: "2026-11-10", endsOn: "2026-11-11", type: "sale"),
                    // Half past midnight in Japan, still the 10th in UTC and
                    // further west.
                    event("today", on: "2026-11-11", at: "2026-11-10T15:30:00Z"),
                    event("ongoing", on: "2026-11-11", state: "ongoing"),
                    event("last-day", on: "2026-11-23"),
                ])
            ], from: cachedDay)

        let shown = await show(read, today: cachedDay.addingDays(1), with: try reader())

        #expect(
            shown?.ids == ["sale-closing", "sale-closing-today", "today", "ongoing", "last-day"])
    }

    @Test func theRestOfThePageIsLimitedToTheDaysAskedFor() async throws {
        let images = [
            ("last-week", "2026-11-02", "2026-11-10"), ("this-week", "2026-11-09", "2026-11-11"),
            ("next-week", "2026-11-16", "2026-11-22"),
        ].map { id, start, end in
            [
                "id": id, "kind": "schedule", "mediaStatus": "ready", "periodStart": start,
                "periodEnd": end,
            ]
        }
        await seed(
            [
                try body(
                    dailyEvents(from: cachedDay), images: images,
                    dayCounts: ["2026-11-10": 3, "2026-11-11": 2, "2026-11-23": 1])
            ], from: cachedDay)
        let today = cachedDay.addingDays(1)

        let result = try #require(await reader().cachedResult(from: today, to: today.addingDays(13)))

        let page = result.page
        #expect(page.scheduleImages.map(\.id) == ["this-week", "next-week"])
        #expect(page.dayCounts == [today: 2, cachedDay.addingDays(13): 1])
        #expect(page.total == 13)
        #expect(page.hasNext == false)
        #expect(page.revision == 7)
        // The dates around the cached range are not the ones around this one.
        #expect(page.adjacent == ArchiveAdjacent())
    }

    /// Which of a range's two cached pages was fetched first.
    enum OldestPage: CaseIterable, Sendable {
        case first, last
    }

    @Test(arguments: Read.allCases, OldestPage.allCases)
    func everyPageIsReadAndTheOldestFetchTimeKept(_ read: Read, oldest: OldestPage) async throws {
        let older = fetchedAt.addingTimeInterval(-60)
        await seed(
            [
                try body(
                    [event("yesterday", on: "2026-11-10"), event("first", on: "2026-11-11")],
                    hasNext: true),
                try body([event("second", on: "2026-11-12")]),
            ], from: cachedDay, fetchedAt: oldest == .first ? [older, fetchedAt] : [fetchedAt, older])

        let shown = await show(read, today: cachedDay.addingDays(1), with: try reader())

        #expect(shown == Shown(ids: ["first", "second"], isFromCache: true, fetchedAt: older))
    }

    @Test(arguments: Read.allCases)
    func theLatestCompleteEarlierRangeIsShown(_ read: Read) async throws {
        await seed([try body([event("two-days-before", on: "2026-11-14")])], from: cachedDay)
        await seed(
            [try body([event("day-before", on: "2026-11-14")])], from: cachedDay.addingDays(1),
            fetchedAt: [fetchedAt.addingTimeInterval(86_400)])
        let today = cachedDay.addingDays(2)

        #expect(
            await show(read, today: today, with: try reader())
                == Shown(
                    ids: ["day-before"], isFromCache: true,
                    fetchedAt: fetchedAt.addingTimeInterval(86_400)))
    }

    @Test(arguments: Read.allCases)
    func anEarlierRangeWithAMissingPageIsPassedOver(_ read: Read) async throws {
        await seed([try body([event("complete", on: "2026-11-14")])], from: cachedDay)
        await seed(
            [try body([event("incomplete", on: "2026-11-14")], hasNext: true)],
            from: cachedDay.addingDays(1))
        let today = cachedDay.addingDays(2)

        #expect(
            await show(read, today: today, with: try reader())
                == Shown(ids: ["complete"], isFromCache: true, fetchedAt: fetchedAt))
    }

    @Test(arguments: Read.allCases)
    func theRangesOwnCachedPagesComeFirst(_ read: Read) async throws {
        let today = cachedDay.addingDays(1)
        let ownFetchedAt = fetchedAt.addingTimeInterval(3_600)
        await seed([try body([event("earlier", on: "2026-11-14")])], from: cachedDay)
        await seed([try body([event("own", on: "2026-11-14")])], from: today, fetchedAt: [ownFetchedAt])

        #expect(
            await show(read, today: today, with: try reader())
                == Shown(ids: ["own"], isFromCache: true, fetchedAt: ownFetchedAt))
    }

    @Test func aFreshReadWinsOverAnEarlierRange() async throws {
        let today = cachedDay.addingDays(1)
        await seed([try body([event("earlier", on: "2026-11-14")])], from: cachedDay)
        let fresh = try body([event("fresh", on: "2026-11-14")])

        let result = try await reader([.success(TransportResponse(data: fresh, statusCode: 200))])
            .readResult(from: today, to: today.addingDays(13))

        #expect(result.isFromCache == false)
        #expect(result.page.events.map(\.id) == ["fresh"])
    }

    @Test(arguments: Read.allCases)
    func anotherServersRangeIsNotShown(_ read: Read) async throws {
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)
        let other = try reader(server: "https://other.example.com")

        #expect(await show(read, today: cachedDay.addingDays(1), with: other) == nil)
    }

    @Test func aCancelledReadIsNotAnsweredWithAnEarlierRange() async throws {
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)
        let today = cachedDay.addingDays(1)
        let reader = try reader([.failure(URLError(.cancelled))])

        await #expect(throws: APIError.cancelled) {
            try await reader.readResult(from: today, to: today.addingDays(13))
        }
    }

    @Test func aReadCancelledWhileItFailsIsNotAnsweredWithAnEarlierRange() async throws {
        await seed([try body(dailyEvents(from: cachedDay))], from: cachedDay)
        let today = cachedDay.addingDays(1)
        let reader = CalendarReader(
            client: try APIClient(
                baseURL: try #require(URL(string: baseURL)),
                transport: ClosureTransport { _ in
                    withUnsafeCurrentTask { $0?.cancel() }
                    throw URLError(.notConnectedToInternet)
                }, cache: cache))

        let read = Task { try await reader.readResult(from: today, to: today.addingDays(13)) }

        await #expect(throws: APIError.self) { try await read.value }
    }

    @Test func aMonthIsNeverFilledFromAnotherMonthsGrid() async throws {
        // December's grid starts on 30 November, inside November's.
        let november = JapanDate(year: 2026, month: 11, day: 10)
        let december = JapanDate(year: 2026, month: 12, day: 1)
        let grid = november.monthGrid
        let first = try #require(grid.first)
        let last = try #require(grid.last)
        try #require(december.monthGrid.first.map { (first...last).contains($0) } == true)
        await seed([try body([event("december", on: "2026-12-01")])], from: first, to: last)
        let reader = try reader()

        await #expect(throws: APIError.offline) {
            try await reader.month(containing: december)
        }
        #expect(try await reader.month(containing: november).isStale)
    }
}
