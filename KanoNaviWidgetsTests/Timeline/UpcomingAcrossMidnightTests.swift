import Foundation
import KanoNaviCore
import Testing

/// The service lists an entry in a calendar range by the Japan date it
/// starts on, so a stream that began before midnight in Japan is in the
/// range of the day before. The widget still shows it while it is live, or
/// started and not yet over.
struct UpcomingAcrossMidnightTests {
    /// 00:30 JST on 4 December, still the 3rd in UTC and further west.
    private static let now = CalendarFixture.date("2026-12-03T15:30:00Z")

    private static let records: [[String: Any]] = [
        // 18:00–19:00 JST on the 3rd: over before midnight.
        CalendarFixture.event(
            id: "evening", day: "2026-12-03", startsAt: "2026-12-03T09:00:00Z",
            endsAt: "2026-12-03T10:00:00Z", state: "done"),
        // 22:00 JST on the 3rd until 02:00 on the 4th.
        CalendarFixture.event(
            id: "late", day: "2026-12-03", startsAt: "2026-12-03T13:00:00Z",
            endsAt: "2026-12-03T17:00:00Z", state: "live"),
        // 23:00 JST on the 3rd without an end, which the read before it
        // started still lists as upcoming.
        CalendarFixture.event(id: "unconfirmed", day: "2026-12-03", startsAt: "2026-12-03T14:00:00Z"),
        // 20:00 JST on the 4th.
        CalendarFixture.event(id: "tonight", day: "2026-12-04", startsAt: "2026-12-04T11:00:00Z"),
    ]

    private func schedule(at now: Date) async throws -> (WidgetSchedule, CalendarRangeTransport) {
        let transport = CalendarRangeTransport(
            records: try JSONSerialization.data(withJSONObject: Self.records))
        let loader = UpcomingLoader(
            client: try APIClient(
                baseURL: try #require(URL(string: "https://api.example.com")), transport: transport,
                cache: MemoryResponseCache()))
        let result = try #require(await loader.load(now: now))
        let schedule = WidgetSchedule(
            result: result, language: .en, interfaceLocale: Locale(identifier: "en_US"))
        return (schedule, transport)
    }

    @Test func aStreamLiveAcrossMidnightLeadsTheWidget() async throws {
        let (schedule, transport) = try await schedule(at: Self.now)

        let lead = try #require(schedule.next(at: Self.now))
        #expect(lead.eventID == "late")
        #expect(lead.status(at: Self.now) == .live)
        // One read per reload.
        #expect(await transport.ranges.count == 1)
    }

    @Test func eachEntryStillToComeIsShownOnce() async throws {
        let (schedule, _) = try await schedule(at: Self.now)

        let current = schedule.current(at: Self.now)
        #expect(current.map(\.eventID) == ["late", "unconfirmed", "tonight"])
        #expect(current.first { $0.eventID == "unconfirmed" }?.status(at: Self.now) == .started)
    }

    @Test func aStreamOfTheDayBeforeLeavesOnceItEnds() async throws {
        // 02:00 JST on the 4th: "late" has ended and "unconfirmed" is three
        // hours past its start.
        let later = CalendarFixture.date("2026-12-03T17:00:00Z")
        let (schedule, _) = try await schedule(at: later)

        #expect(schedule.current(at: later).map(\.eventID) == ["tonight"])
    }

    @Test func theDaysAreGroupedUnderToday() async throws {
        let (schedule, _) = try await schedule(at: Self.now)

        let days = schedule.upcomingDays(at: Self.now, lineBudget: 10)
        #expect(days.map(\.date.description) == ["2026-12-04"])
        #expect(days.first?.items.map(\.eventID) == ["late", "unconfirmed", "tonight"])
    }
}
