import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// The dashboard and the calendar can hold different times for one entry. Its
/// reminder takes the time read from the service most recently.
///
/// The time limit ends a wait for a gate that a regression never reaches.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RescheduledReminderTests {
    private struct Harness {
        let controller: NotificationController
        let center: MockUserNotificationCenterClient
        let transport: StubNotificationTransport
        let stateStore: MemoryNotificationStateStore
    }

    private let oldStart: Date
    private let newStart: Date
    private let cache = MemoryResponseCache()

    init() {
        // A whole second, as the service's timestamps carry.
        oldStart = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 + 2 * 60 * 60).rounded())
        newStart = oldStart.addingTimeInterval(3 * 60 * 60)
    }

    private func makeHarness(
        cache: any ResponseCache,
        handler: @escaping @Sendable (URLRequest) throws -> TransportResponse
    ) throws -> Harness {
        let suiteName = "com.yexca.kanonavi.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        let preferencesStore = NotificationPreferencesStore(defaults: defaults)
        preferencesStore.save(NotificationPreferences(isEnabled: true))

        let transport = StubNotificationTransport(handler: handler)
        let client = try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: cache
        )
        let center = MockUserNotificationCenterClient(status: .authorized)
        let stateStore = MemoryNotificationStateStore()
        let controller = NotificationController(
            client: client,
            calendar: CalendarReader(client: client),
            stateStore: stateStore,
            preferencesStore: preferencesStore,
            center: center,
            backgroundScheduler: MockBackgroundRefreshScheduler(),
            defaults: defaults
        )
        return Harness(
            controller: controller, center: center, transport: transport, stateStore: stateStore)
    }

    private func stream(at start: Date) -> [String: Any] {
        NotificationFixtures.streamJSON(id: "moved", startsAt: start)
    }

    private func calendar(at start: Date) throws -> Data {
        try NotificationFixtures.calendarPageData(events: [stream(at: start)])
    }

    private func dashboard(at start: Date, revision: Int) throws -> Dashboard {
        try NotificationFixtures.dashboard(events: [stream(at: start)], revision: revision)
    }

    private func dashboardData(at start: Date, revision: Int) throws -> Data {
        try NotificationFixtures.dashboardData(events: [stream(at: start)], revision: revision)
    }

    /// Answers calendar and dashboard requests with the given bodies; a
    /// request without one finds the service offline.
    private static func responder(
        calendar: Data? = nil, dashboard: Data? = nil
    ) -> @Sendable (URLRequest) throws -> TransportResponse {
        { request in
            let isCalendar = request.url?.path.contains("/calendar") == true
            guard let data = isCalendar ? calendar : dashboard else {
                throw URLError(.notConnectedToInternet)
            }
            return TransportResponse(data: data, statusCode: 200)
        }
    }

    /// The start time the only pending reminder is set ten minutes ahead of.
    private func remindedStart(_ harness: Harness) async throws -> Date? {
        let reminders = await harness.center.addedPayloads.filter { $0.triggerDate != nil }
        #expect(reminders.map(\.id) == ["kanonavi.reminder.event.moved.tenMinutes"])
        return try #require(reminders.first).triggerDate?.addingTimeInterval(10 * 60)
    }

    @Test func refreshUsesACalendarReadAfterTheDashboard() async throws {
        let harness = try makeHarness(
            cache: cache, handler: Self.responder(calendar: try calendar(at: oldStart)))
        await harness.controller.observeForegroundSnapshot(try dashboard(at: oldStart, revision: 1))
        #expect(try await remindedStart(harness) == oldStart)

        await harness.transport.setHandler(Self.responder(calendar: try calendar(at: newStart)))
        await harness.controller.refreshReminders()

        #expect(try await remindedStart(harness) == newStart)
    }

    @Test func languageChangeKeepsTheCalendarReadAfterTheDashboard() async throws {
        let harness = try makeHarness(
            cache: cache, handler: Self.responder(calendar: try calendar(at: newStart)))
        await harness.controller.observeForegroundSnapshot(try dashboard(at: oldStart, revision: 1))

        await harness.controller.handleLanguageChange()

        #expect(try await remindedStart(harness) == newStart)
    }

    @Test func snapshotReadAfterACachedCalendarSetsTheTime() async throws {
        let harness = try makeHarness(
            cache: cache, handler: Self.responder(calendar: try calendar(at: oldStart)))
        await harness.controller.observeForegroundSnapshot(try dashboard(at: oldStart, revision: 1))
        #expect(try await remindedStart(harness) == oldStart)

        // Offline, the calendar read answers from the pages saved before the
        // new dashboard arrived.
        await harness.transport.setHandler(Self.responder())
        await harness.controller.observeForegroundSnapshot(try dashboard(at: newStart, revision: 2))

        #expect(try await remindedStart(harness) == newStart)
        #expect(await harness.stateStore.load()?.seenEvents["moved"]?.startsAt == newStart)

        await harness.controller.refreshReminders()

        #expect(try await remindedStart(harness) == newStart)
    }

    @Test func backgroundCheckUsesADashboardReadAfterTheCalendar() async throws {
        let harness = try makeHarness(
            cache: EmptyResponseCache(), handler: Self.responder(calendar: try calendar(at: oldStart)))
        await harness.controller.observeForegroundSnapshot(try dashboard(at: oldStart, revision: 1))
        #expect(try await remindedStart(harness) == oldStart)

        await harness.transport.setHandler(
            Self.responder(dashboard: try dashboardData(at: newStart, revision: 2)))
        await harness.controller.performBackgroundRefresh()

        #expect(try await remindedStart(harness) == newStart)
        #expect(await harness.stateStore.load()?.seenEvents["moved"]?.startsAt == newStart)
        let alerts = await harness.center.addedPayloads.filter { $0.triggerDate == nil }
        #expect(
            alerts.map(\.id)
                == ["kanonavi.event.rescheduled.moved.\(Int(newStart.timeIntervalSince1970))"])
    }

    @Test func backgroundCheckUsesACalendarReadAfterTheDashboard() async throws {
        let harness = try makeHarness(
            cache: cache,
            handler: Self.responder(
                calendar: try calendar(at: newStart),
                dashboard: try dashboardData(at: oldStart, revision: 1)))

        await harness.controller.performBackgroundRefresh()

        #expect(try await remindedStart(harness) == newStart)
        #expect(await harness.stateStore.load()?.seenEvents["moved"]?.startsAt == newStart)
    }

    @Test func supersededSnapshotDoesNotReplaceANewerOne() async throws {
        let cache = HoldingResponseCache()
        let harness = try makeHarness(cache: cache, handler: Self.responder())
        let controller = harness.controller
        let superseded = try dashboard(at: oldStart, revision: 1)
        let first = Task { await controller.observeForegroundSnapshot(superseded) }
        try await cache.arrived()

        await controller.observeForegroundSnapshot(try dashboard(at: newStart, revision: 2))
        await cache.resume()
        await first.value
        await controller.refreshReminders()

        #expect(try await remindedStart(harness) == newStart)
    }

    /// Launching offline shows the saved dashboard, which is no newer for
    /// being observed after the calendar was saved.
    @Test func dashboardRestoredFromTheCacheIsAsOldAsItsSavedCopy() async throws {
        let online = try makeHarness(
            cache: cache,
            handler: Self.responder(
                calendar: try calendar(at: newStart),
                dashboard: try dashboardData(at: oldStart, revision: 1)))
        await online.controller.performBackgroundRefresh()

        let offline = try makeHarness(cache: cache, handler: Self.responder())
        await offline.controller.observeForegroundSnapshot(try dashboard(at: oldStart, revision: 1))
        #expect(try await remindedStart(offline) == newStart)

        await offline.controller.refreshReminders()
        #expect(try await remindedStart(offline) == newStart)
    }
}

/// An empty cache that holds its first load of the dashboard.
private actor HoldingResponseCache: ResponseCache {
    private let arrival = TestGate()
    private let release = TestGate()
    private var hasHeld = false

    func load(key: String) async -> CachedResponse? {
        guard hasHeld == false, key.contains("/dashboard") else { return nil }
        hasHeld = true
        await arrival.open()
        try? await release.wait()
        return nil
    }

    func save(_ response: CachedResponse, key: String) async {}
    func remove(key: String) async {}

    /// Returns once a load is held.
    func arrived() async throws {
        try await arrival.wait()
    }

    func resume() async {
        await release.open()
    }
}

/// A cache that keeps nothing.
private struct EmptyResponseCache: ResponseCache {
    func load(key: String) async -> CachedResponse? { nil }
    func save(_ response: CachedResponse, key: String) async {}
    func remove(key: String) async {}
}
