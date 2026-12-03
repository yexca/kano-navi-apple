import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// A reminder sync that another server is selected during writes nothing
/// more: what it read belongs to the server it started on, and the next
/// server's first snapshot replans the reminders.
///
/// The time limit ends a wait for a gate that a regression never reaches.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ReminderSyncServerSwitchTests {
    private static let obsoleteReminderID = "kanonavi.reminder.event.earlier.tenMinutes"

    @MainActor
    private struct Harness {
        let controller: NotificationController
        let center: PausingNotificationCenterClient
        let stateStore: PausingNotificationStateStore
        let nextClient: APIClient
        let pause: CheckpointPause

        /// Runs `work` on the last server and selects the next one while it
        /// waits at the pause.
        func switchServer(during work: @escaping @MainActor (NotificationController) async -> Void)
            async throws
        {
            let controller = controller
            let running = Task { await work(controller) }
            try await pause.arrived()
            controller.switchService(client: nextClient, calendar: CalendarReader(client: nextClient))
            await pause.resume()
            await running.value
            await controller.finishServiceSwitch()
        }
    }

    /// The last server has a saved dashboard with one stream and a calendar
    /// with another; a reminder of an earlier plan is pending. The next
    /// server is offline and has nothing saved.
    private func makeHarness(pausingAt point: CheckpointPause.Point) async throws -> Harness {
        let suiteName = "com.yexca.kanonavi.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        let preferencesStore = NotificationPreferencesStore(defaults: defaults)
        var preferences = NotificationPreferences(isEnabled: true)
        preferences.schedule.newEvents = false
        preferencesStore.save(preferences)

        let start = Date().addingTimeInterval(2 * 60 * 60)
        let dashboard = try NotificationFixtures.dashboardData(
            events: [NotificationFixtures.streamJSON(id: "from-dashboard", startsAt: start)],
            revision: 900
        )
        let calendar = try NotificationFixtures.calendarPageData(events: [
            NotificationFixtures.streamJSON(id: "from-calendar", startsAt: start.addingTimeInterval(60))
        ])
        let lastServer = StubNotificationTransport { request in
            let isCalendar = request.url?.path.contains("/calendar") == true
            return TransportResponse(data: isCalendar ? calendar : dashboard, statusCode: 200)
        }
        let baseURL = try #require(URL(string: "https://last.example.com"))
        let saved = MemoryResponseCache()
        // Saves the last server's dashboard without passing the pause.
        _ = try await APIClient(baseURL: baseURL, transport: lastServer, cache: saved).dashboard(days: 7)

        let pause = CheckpointPause(at: point)
        let lastClient = try APIClient(
            baseURL: baseURL,
            transport: ClosureTransport { request in
                if request.url?.path.contains("/calendar") == true {
                    await pause.pass(.calendarRead)
                }
                return try await lastServer.send(request)
            },
            cache: PausingResponseCache(saved: saved, pause: pause)
        )
        let nextClient = try APIClient(
            baseURL: try #require(URL(string: "https://next.example.com")),
            transport: StubNotificationTransport { _ in throw URLError(.notConnectedToInternet) },
            cache: MemoryResponseCache()
        )

        let center = PausingNotificationCenterClient(pause: pause, pendingIDs: [Self.obsoleteReminderID])
        let stateStore = PausingNotificationStateStore(pause: pause, baseline: nil)
        let controller = NotificationController(
            client: lastClient,
            calendar: CalendarReader(client: lastClient),
            stateStore: stateStore,
            preferencesStore: preferencesStore,
            center: center,
            backgroundScheduler: MockBackgroundRefreshScheduler(),
            defaults: defaults
        )
        return Harness(
            controller: controller, center: center, stateStore: stateStore, nextClient: nextClient,
            pause: pause)
    }

    /// What a language change's sync writes when no server is selected
    /// meanwhile, so the tests below have something to miss.
    @Test func languageChangeWithoutASwitchSchedulesTheLastServersReminders() async throws {
        let harness = try await makeHarness(pausingAt: .calendarRead)
        let controller = harness.controller
        let sync = Task { await controller.handleLanguageChange() }
        try await harness.pause.arrived()
        await harness.pause.resume()
        await sync.value

        #expect(
            harness.center.addedIDs == [
                "kanonavi.reminder.event.from-dashboard.tenMinutes",
                "kanonavi.reminder.event.from-calendar.tenMinutes",
            ])
        #expect(harness.center.removedIDs == [Self.obsoleteReminderID])
    }

    @Test(arguments: [CheckpointPause.Point.calendarRead, .cachedDashboard])
    func switchDuringALanguageChangeWritesNothing(point: CheckpointPause.Point) async throws {
        let harness = try await makeHarness(pausingAt: point)

        try await harness.switchServer { await $0.handleLanguageChange() }

        #expect(harness.center.addedIDs.isEmpty)
        #expect(harness.center.removedIDs.isEmpty)
    }

    /// The next server's calendar cannot be read, so a kept calendar of the
    /// last server would show in its first snapshot.
    @Test func lastServersCalendarFromALanguageChangeIsNotKept() async throws {
        let harness = try await makeHarness(pausingAt: .calendarRead)
        try await harness.switchServer { await $0.handleLanguageChange() }

        await harness.controller.observeForegroundSnapshot(try NotificationFixtures.dashboard(revision: 1))

        #expect(harness.center.addedIDs.isEmpty)
        let baseline = try #require(await harness.stateStore.saved)
        #expect(baseline.lastRevision == 1)
        #expect(baseline.seenEvents.isEmpty)
    }

    /// A snapshot that read the last server and saved its baseline before
    /// the switch schedules none of its reminders after it.
    @Test func switchBeforeASnapshotsRemindersWritesNone() async throws {
        let harness = try await makeHarness(pausingAt: .authorization)
        let dashboard = try NotificationFixtures.dashboard(
            events: [
                NotificationFixtures.streamJSON(
                    id: "from-dashboard", startsAt: Date().addingTimeInterval(2 * 60 * 60))
            ],
            revision: 900
        )

        try await harness.switchServer { await $0.observeForegroundSnapshot(dashboard) }

        #expect(harness.center.addedIDs.isEmpty)
        #expect(harness.center.removedIDs.isEmpty)
        #expect(await harness.stateStore.saved == nil)
    }
}
