import Foundation
import KanoNaviCore
import Testing

/// The service lists an entry in a calendar range by the Japan date it
/// starts on, so an entry in progress for days, such as an exhibition, is
/// only in a range that holds its first day. The widget reads the six days
/// before today for them, which always reach back to this week's Monday.
struct UpcomingInProgressTests {
    /// 12:00 JST on Friday 4 December.
    private static let now = CalendarFixture.date("2026-12-04T03:00:00Z")

    private static let records: [[String: Any]] = [
        // From 10:00 JST on Tuesday the 1st until 18:00 on Sunday the 6th.
        CalendarFixture.event(
            id: "exhibition", day: "2026-12-01", startsAt: "2026-12-01T01:00:00Z",
            endsAt: "2026-12-06T09:00:00Z", state: "ongoing", typeCode: "event"),
        // Over on Wednesday the 2nd.
        CalendarFixture.event(
            id: "over", day: "2026-12-02", startsAt: "2026-12-02T11:00:00Z",
            endsAt: "2026-12-02T12:00:00Z", state: "done"),
        // 20:00 JST on the 4th.
        CalendarFixture.event(id: "tonight", day: "2026-12-04", startsAt: "2026-12-04T11:00:00Z"),
    ]

    private func schedule() async throws -> (WidgetSchedule, CalendarRangeTransport) {
        let transport = CalendarRangeTransport(
            records: try JSONSerialization.data(withJSONObject: Self.records))
        let loader = UpcomingLoader(
            client: try APIClient(
                baseURL: try #require(URL(string: "https://api.example.com")), transport: transport,
                cache: MemoryResponseCache()))
        let result = try #require(await loader.load(now: Self.now))
        let schedule = WidgetSchedule(
            result: result, language: .en, interfaceLocale: Locale(identifier: "en_US"))
        return (schedule, transport)
    }

    @Test func anEntryInProgressSinceEarlierThisWeekIsShown() async throws {
        let (schedule, _) = try await schedule()

        #expect(schedule.current(at: Self.now).map(\.eventID) == ["exhibition", "tonight"])
        let lead = try #require(schedule.next(at: Self.now))
        #expect(lead.eventID == "exhibition")
        #expect(lead.status(at: Self.now) == .ongoing)
    }

    @Test func oneReadCoversTheSixDaysBeforeToday() async throws {
        let (_, transport) = try await schedule()

        // Saturday the 28th through 13 days after today: one read of 20
        // days, within the service's 42.
        let ranges = await transport.ranges
        #expect(ranges == ["2026-11-28"..."2026-12-17"])
    }
}
