import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// A background check that another server is selected during writes nothing
/// more: what it read belongs to the server it started on.
///
/// The time limit ends a wait for a gate that a regression never reaches.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct BackgroundCheckServerSwitchTests {
    private static let obsoleteReminderID = "kanonavi.reminder.event.earlier.tenMinutes"

    @MainActor
    private struct Harness {
        let controller: NotificationController
        let center: PausingNotificationCenterClient
        let stateStore: PausingNotificationStateStore
        let lastServer: StubNotificationTransport
        let nextServer: StubNotificationTransport
        let nextClient: APIClient
        let pause: CheckpointPause

        /// Runs a check on the last server and selects the next one while it
        /// waits at the pause.
        func switchServerDuringCheck() async throws {
            let controller = controller
            let check = Task { await controller.performBackgroundRefresh() }
            try await pause.arrived()
            controller.switchService(client: nextClient, calendar: CalendarReader(client: nextClient))
            // Queued behind the drop of the baseline, so a drop that does not
            // wait for a held save runs before that save does.
            await Task { [stateStore] in _ = await stateStore.saved }.value
            await pause.resume()
            await check.value
            await controller.finishServiceSwitch()
        }
    }

    /// The last server has a known baseline, two new posts to alert about and
    /// two streams to remind of, one in the dashboard and one in the
    /// calendar. The next server is offline.
    private func makeHarness(pausingAt point: CheckpointPause.Point) throws -> Harness {
        let suiteName = "com.yexca.kanonavi.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        let preferencesStore = NotificationPreferencesStore(defaults: defaults)
        var preferences = NotificationPreferences(isEnabled: true)
        preferences.schedule.newEvents = false
        preferencesStore.save(preferences)

        let start = Date().addingTimeInterval(2 * 60 * 60)
        let dashboard = try NotificationFixtures.dashboardData(
            posts: [
                NotificationFixtures.freshPostJSON(id: "first"),
                NotificationFixtures.freshPostJSON(id: "second"),
            ],
            events: [NotificationFixtures.streamJSON(id: "from-dashboard", startsAt: start)],
            revision: 900
        )
        let calendar = try NotificationFixtures.calendarPageData(events: [
            NotificationFixtures.streamJSON(id: "from-calendar", startsAt: start.addingTimeInterval(60))
        ])

        let pause = CheckpointPause(at: point)
        let lastServer = StubNotificationTransport { request in
            let isCalendar = request.url?.path.contains("/calendar") == true
            return TransportResponse(data: isCalendar ? calendar : dashboard, statusCode: 200)
        }
        let lastClient = try APIClient(
            baseURL: try #require(URL(string: "https://last.example.com")),
            transport: ClosureTransport { request in
                let isCalendar = request.url?.path.contains("/calendar") == true
                await pause.pass(isCalendar ? .calendarRead : .dashboardRead)
                return try await lastServer.send(request)
            },
            cache: MemoryResponseCache()
        )
        let nextServer = StubNotificationTransport { _ in throw URLError(.notConnectedToInternet) }
        let nextClient = try APIClient(
            baseURL: try #require(URL(string: "https://next.example.com")),
            transport: nextServer,
            cache: MemoryResponseCache()
        )

        let center = PausingNotificationCenterClient(
            pause: pause, pendingIDs: [Self.obsoleteReminderID])
        let stateStore = PausingNotificationStateStore(
            pause: pause,
            baseline: NotificationBaseline(
                establishedAt: Date().addingTimeInterval(-60 * 60), lastRevision: 899))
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
            controller: controller, center: center, stateStore: stateStore, lastServer: lastServer,
            nextServer: nextServer, nextClient: nextClient, pause: pause)
    }

    private static let alertIDs = ["kanonavi.post.first", "kanonavi.post.second"]
    private static let reminderIDs = [
        "kanonavi.reminder.event.from-dashboard.tenMinutes",
        "kanonavi.reminder.event.from-calendar.tenMinutes",
    ]

    /// What the check writes when no server is selected meanwhile, so the
    /// tests below have something to miss.
    @Test func checkWithoutASwitchWritesEverything() async throws {
        let harness = try makeHarness(pausingAt: .reminder)
        let controller = harness.controller
        let check = Task { await controller.performBackgroundRefresh() }
        try await harness.pause.arrived()
        await harness.pause.resume()
        await check.value

        #expect(harness.center.addedIDs == Self.alertIDs + Self.reminderIDs)
        #expect(harness.center.removedIDs == [Self.obsoleteReminderID])
        #expect(await harness.stateStore.saved?.lastRevision == 900)
    }

    @Test(arguments: [
        CheckpointPause.Point.authorization, .dashboardRead, .calendarRead, .baselineLoad, .baselineSave,
    ])
    func switchBeforeTheAlertsWritesNothing(point: CheckpointPause.Point) async throws {
        let harness = try makeHarness(pausingAt: point)

        try await harness.switchServerDuringCheck()

        #expect(await harness.stateStore.saved == nil)
        #expect(harness.center.addedIDs.isEmpty)
        #expect(harness.center.removedIDs.isEmpty)
    }

    /// With a dashboard of its own the next server would plan reminders on a
    /// foreground return; the last server's must not stand in for it.
    @Test(arguments: [CheckpointPause.Point.dashboardRead, .calendarRead])
    func lastServersDashboardIsNotKeptForTheNext(point: CheckpointPause.Point) async throws {
        let harness = try makeHarness(pausingAt: point)
        try await harness.switchServerDuringCheck()

        await harness.controller.refreshReminders()

        #expect(await harness.nextServer.requestedPaths.isEmpty)
        #expect(harness.center.addedIDs.isEmpty)
    }

    @Test func lastServersCalendarIsNotKeptForTheNext() async throws {
        let harness = try makeHarness(pausingAt: .calendarRead)
        try await harness.switchServerDuringCheck()

        // The next server's calendar cannot be read, so a kept one shows.
        await harness.controller.observeForegroundSnapshot(try NotificationFixtures.dashboard(revision: 1))

        #expect(harness.center.addedIDs.isEmpty)
        let baseline = try #require(await harness.stateStore.saved)
        #expect(baseline.lastRevision == 1)
        #expect(baseline.seenEvents.isEmpty)
    }

    @Test func switchBeforeTheDashboardReadSkipsIt() async throws {
        let harness = try makeHarness(pausingAt: .authorization)

        try await harness.switchServerDuringCheck()

        #expect(await harness.lastServer.requestedPaths.isEmpty)
        #expect(await harness.nextServer.requestedPaths.isEmpty)
    }

    @Test func switchBeforeTheCalendarReadSkipsIt() async throws {
        let harness = try makeHarness(pausingAt: .dashboardRead)

        try await harness.switchServerDuringCheck()

        #expect(await harness.lastServer.requestCount(pathContaining: "/calendar") == 0)
        #expect(await harness.nextServer.requestedPaths.isEmpty)
    }

    @Test func switchWhileAnAlertIsPostedPostsNoMore() async throws {
        let harness = try makeHarness(pausingAt: .alert)

        try await harness.switchServerDuringCheck()

        #expect(harness.center.addedIDs == ["kanonavi.post.first"])
        #expect(harness.center.removedIDs.isEmpty)
        #expect(await harness.stateStore.saved == nil)
    }

    @Test func switchWhilePendingRemindersAreReadLeavesThem() async throws {
        let harness = try makeHarness(pausingAt: .pendingReminders)

        try await harness.switchServerDuringCheck()

        #expect(harness.center.addedIDs == Self.alertIDs)
        #expect(harness.center.removedIDs.isEmpty)
        #expect(await harness.stateStore.saved == nil)
    }

    @Test func switchWhileAReminderIsScheduledSchedulesNoMore() async throws {
        let harness = try makeHarness(pausingAt: .reminder)

        try await harness.switchServerDuringCheck()

        #expect(harness.center.addedIDs == Self.alertIDs + Self.reminderIDs.prefix(1))
        #expect(await harness.stateStore.saved == nil)
    }
}
