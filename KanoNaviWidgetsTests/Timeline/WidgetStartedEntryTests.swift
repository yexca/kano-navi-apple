import Foundation
import Testing
import WidgetKit

/// Entries whose start passes within a timeline read while the service still
/// listed them as upcoming: the service decides whether they went live at the
/// next read, so the widgets keep them until then or until their end.
struct WidgetStartedEntryTests {
    private let now = CalendarFixture.now
    /// 2026-11-10 21:00 JST, the start of the scheduled stream.
    private let start = CalendarFixture.date("2026-11-10T12:00:00Z")
    private let afterStart = CalendarFixture.date("2026-11-10T12:20:00Z")

    private func scheduled(endsAt: String? = nil) -> [String: Any] {
        CalendarFixture.event(
            id: "stream", day: "2026-11-10", startsAt: "2026-11-10T12:00:00Z", endsAt: endsAt)
    }

    @Test func scheduledEntryStaysAfterItsStart() throws {
        let schedule = CalendarFixture.schedule([scheduled()])
        let stream = try #require(schedule.items.first)

        #expect(stream.isPast(at: afterStart) == false)
        #expect(schedule.next(at: afterStart)?.id == "stream#0")
        #expect(stream.isLive(at: afterStart) == false)
    }

    @Test func startedEntryReadsStartedRatherThanLive() throws {
        let stream = try #require(CalendarFixture.schedule([scheduled()]).items.first)
        #expect(stream.status(at: now) == .next)
        #expect(stream.status(at: afterStart) == .started)
        #expect(stream.status(at: afterStart).label.key == "widgetStarted")
    }

    /// Entries the server already marked keep its state after their start.
    @Test(arguments: [("live", WidgetItem.Status.live), ("ongoing", .ongoing)])
    func serverStateKeepsItsLabelAfterTheStart(state: String, status: WidgetItem.Status) throws {
        let record = CalendarFixture.event(
            id: "stream", day: "2026-11-10", startsAt: "2026-11-10T12:00:00Z",
            endsAt: "2026-11-10T14:00:00Z", state: state)
        let item = try #require(CalendarFixture.schedule([record]).items.first)
        #expect(item.status(at: afterStart) == status)
    }

    @Test func timelineEntryAtTheStartStillLeadsWithTheStream() throws {
        let schedule = CalendarFixture.schedule([scheduled()])
        let timeline = UpcomingTimelineBuilder.timeline(for: .schedule(schedule), now: now)
        let atStart = try #require(timeline.entries.first { $0.date == start })

        #expect(atStart.schedule?.next(at: atStart.date)?.id == "stream#0")
        #expect(atStart.relevance?.score == 0.1)
    }

    @Test func scheduledEntryLeavesAtItsEnd() throws {
        let schedule = CalendarFixture.schedule([scheduled(endsAt: "2026-11-10T14:00:00Z")])
        let end = CalendarFixture.date("2026-11-10T14:00:00Z")

        #expect(schedule.next(at: end.addingTimeInterval(-1))?.id == "stream#0")
        #expect(schedule.current(at: end).isEmpty)
    }

    @Test func scheduledEntryWithoutAnEndLeavesThreeHoursAfterItsStart() throws {
        let schedule = CalendarFixture.schedule([scheduled()])
        let limit = CalendarFixture.date("2026-11-10T15:00:00Z")

        #expect(schedule.next(at: limit.addingTimeInterval(-1))?.id == "stream#0")
        #expect(schedule.current(at: limit).isEmpty)
        let timeline = UpcomingTimelineBuilder.timeline(for: .schedule(schedule), now: now)
        #expect(timeline.entries.map(\.date) == [now, start, limit])
    }

    /// States in which the service has decided an entry whose start passed
    /// is not on the widget any more.
    @Test(arguments: ["done", "cancelled", "pending"])
    func entryTheServiceSettledLeavesAtItsStart(state: String) {
        let record = CalendarFixture.event(
            id: "stream", day: "2026-11-10", startsAt: "2026-11-10T12:00:00Z", state: state)
        #expect(CalendarFixture.schedule([record]).current(at: afterStart).isEmpty)
    }

    @Test func saleOpeningLeavesOnceItOpens() {
        let record = CalendarFixture.event(
            id: "sale", day: "2026-11-10", startsAt: "2026-11-10T12:00:00Z", typeCode: "sale",
            entries: [
                .init(day: "2026-11-10", startsAt: "2026-11-10T12:00:00Z", saleMark: "opens"),
                .init(day: "2026-11-12", startsAt: "2026-11-12T09:00:00Z", saleMark: "closes"),
            ])
        let schedule = CalendarFixture.schedule([record])
        #expect(schedule.current(at: afterStart).map(\.id) == ["sale#1"])
    }

    @Test func dateOnlyEntryIsNextThroughItsJapanDay() throws {
        let record = CalendarFixture.event(
            id: "release", day: "2026-11-10", startsAt: nil, typeCode: "release")
        let release = try #require(CalendarFixture.schedule([record]).items.first)
        /// 2026-11-10 01:00 JST.
        let earlyInItsDay = CalendarFixture.date("2026-11-09T16:00:00Z")
        #expect(release.status(at: earlyInItsDay) == .next)
        #expect(release.isPast(at: CalendarFixture.date("2026-11-10T15:00:00Z")))
    }
}
