import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// Links to one entry: the entry opens as the service has it when the link is
/// opened, wherever it is, and the app's own copy opens when the service
/// cannot be read.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ScheduleEventLinkTests {
    private let october = JapanDate(year: 2026, month: 10, day: 1)
    private let november = JapanDate(year: 2026, month: 11, day: 1)
    private let december = JapanDate(year: 2026, month: 12, day: 1)

    /// A model whose links wait for the service as long as it takes.
    private func model(_ stub: StubMonthLoader) -> ScheduleModel {
        ScheduleModel(
            loader: { try await stub.load($0) }, today: { ScheduleFixtures.today },
            linkPatience: { try? await Task.sleep(for: .seconds(86_400)) })
    }

    private func model(
        _ held: HeldMonthLoader,
        patience: @escaping ScheduleModel.LinkPatience = { try? await Task.sleep(for: .seconds(86_400)) }
    ) -> ScheduleModel {
        ScheduleModel(
            loader: { try await held.load($0) }, today: { ScheduleFixtures.today }, linkPatience: patience)
    }

    private func month(
        _ month: JapanDate, _ events: [ScheduleEvent] = [], next: JapanDate? = nil, isStale: Bool = false,
        fetchedAt: Date? = nil
    ) -> Result<ScheduleMonthResult, APIError> {
        .success(
            ScheduleFixtures.month(
                containing: month, events: events, adjacent: ArchiveAdjacent(next: next), isStale: isStale,
                fetchedAt: fetchedAt))
    }

    private func copy(_ event: ScheduleEvent, fetchedAt: Date? = nil) -> ScheduleEventCopy {
        ScheduleEventCopy(event: event, fetchedAt: fetchedAt)
    }

    private func sale(opens: String, closes: String) throws -> ScheduleEvent {
        try ScheduleFixtures.event(
            id: "sale", startsOn: opens, typeCode: "sale",
            calendarEntries: [
                ["saleMark": "opens", "startsOn": opens, "timePrecision": "date"],
                ["saleMark": "closes", "startsOn": closes, "timePrecision": "date"],
            ])
    }

    // MARK: - The entry as the service has it

    @Test func entryAddedAfterItsMonthWasReadOpens() async throws {
        let event = try ScheduleFixtures.event(
            id: "new", startsOn: "2026-11-20", startsAt: "2026-11-20T12:00:00Z")
        let model = model(
            StubMonthLoader([
                october: [month(october)], november: [month(november), month(november, [event])],
                december: [month(december)],
            ]))
        await model.loadMonths(around: november)

        let found = await model.focusEvent(id: "new")

        #expect(found == event)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 11, day: 20))
        #expect(model.entries(on: model.selectedDate).map(\.event) == [event])
    }

    @Test func rescheduledEntryOpensAtItsNewTimeBesideAReload() async throws {
        let old = try ScheduleFixtures.event(
            id: "moved", startsOn: "2026-11-20", startsAt: "2026-11-20T12:00:00Z")
        let new = try ScheduleFixtures.event(
            id: "moved", startsOn: "2026-11-21", startsAt: "2026-11-21T10:00:00Z")
        let model = model(
            StubMonthLoader([november: [month(november, [old]), month(november, [new])]]))
        await model.loadIfNeeded()

        async let reload: Void = model.reloadAfterChange()
        let found = await model.focusEvent(id: "moved")
        await reload

        #expect(found == new)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 11, day: 21))
        #expect(model.entries(on: JapanDate(year: 2026, month: 11, day: 20)).isEmpty)
    }

    @Test func entryMovedToAnotherLoadedMonthOpensThere() async throws {
        let old = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-20")
        let new = try ScheduleFixtures.event(id: "moved", startsOn: "2026-12-20")
        let model = model(
            StubMonthLoader([
                october: [month(october)], november: [month(november, [old]), month(november)],
                december: [month(december), month(december, [new])],
            ]))
        await model.loadMonths(around: november)

        let found = await model.focusEvent(id: "moved")

        #expect(found == new)
        #expect(model.displayedMonth == december)
        #expect(model.entries(on: JapanDate(year: 2026, month: 12, day: 20)).map(\.event) == [new])
    }

    /// November's six weeks end with the first days of December, so its read
    /// alone finds the entry; December's list must show it all the same.
    @Test func monthOfAnEntryFoundInAnotherMonthsWeeksIsReadToo() async throws {
        let old = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-20")
        let new = try ScheduleFixtures.event(id: "moved", startsOn: "2026-12-03")
        let model = model(
            StubMonthLoader([
                november: [month(november, [old]), month(november, [new])],
                december: [month(december), month(december, [new])],
            ]))
        await model.loadMonths(around: november)

        let found = await model.focusEvent(id: "moved")

        #expect(found == new)
        #expect(model.entries(on: JapanDate(year: 2026, month: 12, day: 3)).map(\.event) == [new])
    }

    @Test func readRunningSinceBeforeTheLinkIsNotItsAnswer() async throws {
        let old = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-20")
        let new = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-21")
        let held = HeldMonthLoader()
        let model = model(held)
        let earlier = Task { await model.load(november) }
        await held.waitForRequests(1)

        let link = Task { await model.focusEvent(id: "moved", known: copy(old)) }
        await held.waitForRequests(2)
        await held.answer(1, with: month(november, [new]))
        let found = await held.value(of: link)
        await held.answer(0, with: month(november, [old]))
        await held.value(of: earlier)

        #expect(await held.requests == [november, november])
        #expect(found == new)
        // The earlier read, answered last, does not replace the later one.
        #expect(model.month?.events == [new])
    }

    @Test func entryTheServiceNoLongerHasDoesNotOpen() async throws {
        let event = try ScheduleFixtures.event(id: "withdrawn", startsOn: "2026-11-20")
        let model = model(
            StubMonthLoader([
                october: [month(october)], november: [month(november, [event]), month(november)],
                december: [month(december)],
            ]))
        await model.loadIfNeeded()

        let found = await model.focusEvent(id: "withdrawn", known: copy(event))

        #expect(found == nil)
        #expect(model.selectedDate == ScheduleFixtures.today)
    }

    // MARK: - Entries in other months

    @Test func saleTheDashboardKnowsOpensAtItsOpeningMonthsAgo() async throws {
        let march = JapanDate(year: 2026, month: 3, day: 1)
        let sale = try sale(opens: "2026-03-05", closes: "2027-04-20")
        let stub = StubMonthLoader([november: [month(november)], march: [month(march, [sale])]])
        let model = model(stub)
        await model.loadIfNeeded()

        let found = await model.focusEvent(id: "sale", known: copy(sale))

        #expect(found == sale)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 3, day: 5))
        #expect(model.displayedMonth == march)
        #expect(await stub.requests == [november, march])
    }

    @Test func saleNothingKnowsIsFoundAtItsCloseMonthsAhead() async throws {
        let april = JapanDate(year: 2027, month: 4, day: 1)
        let sale = try sale(opens: "2026-03-05", closes: "2027-04-20")
        let model = model(
            StubMonthLoader([
                october: [month(october)], november: [month(november)],
                december: [month(december, next: JapanDate(year: 2027, month: 4, day: 20))],
                april: [month(april, [sale])],
            ]))

        let found = await model.focusEvent(id: "sale")

        #expect(found == sale)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 3, day: 5))
    }

    @Test func entryMonthsAheadIsFoundThroughTheMonthsWithEntries() async throws {
        let february = JapanDate(year: 2027, month: 2, day: 1)
        let august = JapanDate(year: 2027, month: 8, day: 1)
        let event = try ScheduleFixtures.event(id: "far", startsOn: "2027-08-15")
        let stub = StubMonthLoader([
            october: [month(october)], november: [month(november)],
            december: [month(december, next: JapanDate(year: 2027, month: 2, day: 9))],
            february: [month(february, next: JapanDate(year: 2027, month: 8, day: 15))],
            august: [month(august, [event])],
        ])
        let model = model(stub)

        let found = await model.focusEvent(id: "far")

        #expect(found == event)
        #expect(model.selectedDate == JapanDate(year: 2027, month: 8, day: 15))
        // The months between, without entries, are not read.
        #expect(Set(await stub.requests) == [october, november, december, february, august])
    }

    @Test func lastMonthsEntryOpens() async throws {
        let event = try ScheduleFixtures.event(id: "last-month", startsOn: "2026-10-08")
        let model = model(
            StubMonthLoader([
                october: [month(october, [event])], november: [month(november)],
                december: [month(december)],
            ]))

        let found = await model.focusEvent(id: "last-month")

        #expect(found == event)
        #expect(model.displayedMonth == october)
    }

    @Test func searchForAnUnknownEntryEnds() async {
        let stub = EndlessMonthLoader()
        let model = ScheduleModel(
            loader: { await stub.load($0) }, today: { ScheduleFixtures.today })

        let found = await model.focusEvent(id: "missing")

        #expect(found == nil)
        // October, November and December, then four later months with
        // entries, although every month has entries after it.
        let reads = await stub.count
        #expect(reads == 7)
    }

    @Test func searchForADeletedEntryStaysSmall() async throws {
        let deleted = try ScheduleFixtures.event(id: "deleted", startsOn: "2026-11-20")
        let stub = EndlessMonthLoader()
        let model = ScheduleModel(
            loader: { await stub.load($0) }, today: { ScheduleFixtures.today },
            linkPatience: { try? await Task.sleep(for: .seconds(86_400)) })

        let found = await model.focusEvent(id: "deleted", known: copy(deleted))

        #expect(found == nil)
        #expect(model.selectedDate == ScheduleFixtures.today)
        // November, where the app knew it, with October and December, then
        // four later months with entries.
        let reads = await stub.count
        #expect(reads == 7)
    }

    // MARK: - Without the service

    @Test func loadedCopyOpensWhenItsMonthCannotBeRead() async throws {
        let event = try ScheduleFixtures.event(id: "kept", startsOn: "2026-11-20")
        let stub = StubMonthLoader([november: [month(november, [event]), .failure(.offline)]])
        let model = model(stub)
        await model.loadIfNeeded()

        let found = await model.focusEvent(id: "kept")

        #expect(found == event)
        #expect(model.entries(on: JapanDate(year: 2026, month: 11, day: 20)).map(\.event) == [event])
        #expect(model.notice == .updateFailed)
        // Nothing else is asked of a service that cannot be read.
        #expect(await stub.requests == [november, november])
    }

    @Test func dashboardsCopyOpensWhenItsMonthCannotBeRead() async throws {
        let sale = try sale(opens: "2026-03-05", closes: "2027-04-20")
        let model = model(StubMonthLoader([:]))

        let found = await model.focusEvent(id: "sale", known: copy(sale))

        #expect(found == sale)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 3, day: 5))
    }

    @Test func entryOfACachedMonthOpensOffline() async throws {
        let event = try ScheduleFixtures.event(id: "cached", startsOn: "2026-12-14")
        let model = model(
            StubMonthLoader([
                november: [month(november, isStale: true)],
                december: [month(december, [event], isStale: true)],
            ]))

        let found = await model.focusEvent(id: "cached")

        #expect(found == event)
        #expect(model.displayedMonth == december)
    }

    /// The entry moved from the 20th to the 21st; the app has both copies,
    /// received a minute apart, one from the dashboard and one from a month.
    @Test(arguments: [true, false], [true, false])
    func copyReceivedLastOpensWhenItsMonthCannotBeRead(isDashboardLast: Bool, isLoaded: Bool) async throws {
        let old = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-20")
        let new = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-21")
        let earlier = Date(timeIntervalSince1970: 1_794_280_000)
        let later = earlier.addingTimeInterval(60)
        let dashboard =
            isDashboardLast ? copy(new, fetchedAt: later) : copy(old, fetchedAt: earlier)
        let inMonth =
            isDashboardLast ? (event: old, fetchedAt: earlier) : (event: new, fetchedAt: later)
        // A loaded month's reread fails; another month's read is its saved copy.
        let read = month(november, [inMonth.event], isStale: isLoaded == false, fetchedAt: inMonth.fetchedAt)
        let model = model(StubMonthLoader([november: isLoaded ? [read, .failure(.offline)] : [read]]))
        if isLoaded { await model.loadIfNeeded() }

        let found = await model.focusEvent(id: "moved", known: dashboard)

        #expect(found == new)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 11, day: 21))
    }

    @Test(arguments: [true, false])
    func copyReceivedLastOpensWhenTheServiceDoesNotAnswerInTime(isDashboardLast: Bool) async throws {
        let old = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-20")
        let new = try ScheduleFixtures.event(id: "moved", startsOn: "2026-11-21")
        let earlier = Date(timeIntervalSince1970: 1_794_280_000)
        let later = earlier.addingTimeInterval(60)
        let held = HeldMonthLoader()
        let patience = LoadGate()
        let model = model(held, patience: { await patience.enter() })
        let load = Task { await model.load(november) }
        await held.waitForRequests(1)
        await held.answer(
            0,
            with: month(
                november, [isDashboardLast ? old : new], fetchedAt: isDashboardLast ? earlier : later))
        await held.value(of: load)

        let dashboard =
            isDashboardLast ? copy(new, fetchedAt: later) : copy(old, fetchedAt: earlier)
        let link = Task { await model.focusEvent(id: "moved", known: dashboard) }
        await held.waitForRequests(2)
        await patience.open()

        #expect(await held.value(of: link) == new)
        await held.cancelRest()
    }

    @Test func copyOpensWhenTheServiceDoesNotAnswerInTime() async throws {
        let event = try ScheduleFixtures.event(id: "slow", startsOn: "2026-11-20")
        let held = HeldMonthLoader()
        let patience = LoadGate()
        let model = model(held, patience: { await patience.enter() })

        let link = Task { await model.focusEvent(id: "slow", known: copy(event)) }
        await held.waitForRequests(1)
        await patience.open()
        let found = await held.value(of: link)

        #expect(found == event)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 11, day: 20))
        await held.cancelRest()
    }

    // MARK: - Cancelled links

    @Test func cancelledLinkReturnsWithoutItsReadAndSelectsNothing() async throws {
        let event = try ScheduleFixtures.event(id: "first", startsOn: "2026-11-20")
        let held = HeldMonthLoader()
        let model = model(held)

        let link = Task { await model.focusEvent(id: "first", known: copy(event)) }
        await held.waitForRequests(1)
        link.cancel()
        let found = await held.value(of: link)

        #expect(found == nil)
        #expect(model.selectedDate == ScheduleFixtures.today)
        await held.cancelRest()
    }

    @Test func newerLinkWinsOverOneStillReading() async throws {
        let first = try ScheduleFixtures.event(id: "first", startsOn: "2026-11-20")
        let second = try ScheduleFixtures.event(id: "second", startsOn: "2026-12-08")
        let held = HeldMonthLoader()
        let model = model(held)

        let earlier = Task { await model.focusEvent(id: "first", known: copy(first)) }
        await held.waitForRequests(1)
        earlier.cancel()
        let newer = Task { await model.focusEvent(id: "second", known: copy(second)) }
        await held.waitForRequests(2)
        await held.answer(1, with: month(december, [second]))
        let opened = await held.value(of: newer)
        await held.answer(0, with: month(november, [first]))
        let dropped = await held.value(of: earlier)

        #expect(opened == second)
        #expect(dropped == nil)
        #expect(model.selectedDate == JapanDate(year: 2026, month: 12, day: 8))
    }
}

/// Answers every month as empty and names an entry in the month after its
/// weeks end, without end.
private actor EndlessMonthLoader {
    private(set) var count = 0

    func load(_ month: JapanDate) -> ScheduleMonthResult {
        count += 1
        return ScheduleFixtures.month(
            containing: month, events: [], adjacent: ArchiveAdjacent(next: month.addingMonths(1)))
    }
}
