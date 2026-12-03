import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// Turning notifications, or a kind of reminder, off while reminders are
/// being scheduled leaves only what the new preferences ask for: a sync that
/// began before the change adds nothing after it.
///
/// The time limit ends a wait that a regression never finishes.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NotificationsOffDuringSyncTests {
    private struct Harness {
        let controller: NotificationController
        let center: HeldReminderCenterClient
        let dashboard: Dashboard
    }

    private static let streamIDs = (1...12).map { String(format: "s%02d", $0) }

    private static func reminderIDs(lead: EventReminderLead) -> Set<String> {
        guard lead != .off else { return [] }
        return Set(streamIDs.map { "kanonavi.reminder.event.\($0).\(lead.rawValue)" })
    }

    /// Twelve streams two hours ahead, in the dashboard and the calendar, and
    /// notifications on with reminders ten minutes before each.
    private func makeHarness() throws -> Harness {
        let suiteName = "com.yexca.kanonavi.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        let preferencesStore = NotificationPreferencesStore(defaults: defaults)
        preferencesStore.save(NotificationPreferences(isEnabled: true, eventReminderLead: .tenMinutes))

        let start = Date().addingTimeInterval(2 * 60 * 60)
        let streams = Self.streamIDs.enumerated().map { index, id in
            NotificationFixtures.streamJSON(id: id, startsAt: start.addingTimeInterval(Double(index) * 60))
        }
        let calendar = try NotificationFixtures.calendarPageData(events: streams)
        let transport = StubNotificationTransport { request in
            guard request.url?.path.contains("/calendar") == true else {
                throw URLError(.notConnectedToInternet)
            }
            return TransportResponse(data: calendar, statusCode: 200)
        }
        let client = try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: MemoryResponseCache()
        )
        let center = HeldReminderCenterClient()
        let controller = NotificationController(
            client: client,
            calendar: CalendarReader(client: client),
            stateStore: MemoryNotificationStateStore(),
            preferencesStore: preferencesStore,
            center: center,
            backgroundScheduler: MockBackgroundRefreshScheduler(),
            defaults: defaults
        )
        return Harness(
            controller: controller, center: center,
            dashboard: try NotificationFixtures.dashboard(events: streams, revision: 1))
    }

    /// Changes the preferences while a snapshot's sync waits in its first
    /// reminder's `add`, and lets the change run as far as it can before
    /// that `add` finishes.
    ///
    /// The center never suspends its caller, so once it has seen the
    /// change's read of the authorization, the change has run until it
    /// waits or finishes.
    private func changeDuringSync(
        _ harness: Harness, _ change: (NotificationController) async -> Void
    ) async throws {
        let controller = harness.controller
        let sync = Task { await controller.observeForegroundSnapshot(harness.dashboard) }
        try await harness.center.heldReminderArrived()
        let reads = harness.center.authorizationReads

        await change(controller)
        while harness.center.authorizationReads == reads {
            try Task.checkCancellation()
            await Task.yield()
        }
        await harness.center.finishHeldReminder()
        await sync.value
    }

    /// Waits until the change has read the pending reminders, after the
    /// sync's own read. Nothing the center does suspends, so the change has
    /// then finished.
    private func waitForTheChangesWrite(_ harness: Harness) async throws {
        while harness.center.pendingReads < 2 {
            try Task.checkCancellation()
            await Task.yield()
        }
    }

    @Test func turningNotificationsOffLeavesNoReminder() async throws {
        let harness = try makeHarness()

        try await changeDuringSync(harness) { await $0.setMasterEnabled(false) }
        try await waitForTheChangesWrite(harness)

        #expect(harness.controller.preferences.isEnabled == false)
        #expect(harness.center.addedIDs == ["kanonavi.reminder.event.s01.tenMinutes"])
        #expect(harness.center.pendingIDs.isEmpty)
    }

    @Test(arguments: [EventReminderLead.off, .thirtyMinutes])
    func changingTheReminderLeadLeavesOnlyTheNewReminders(lead: EventReminderLead) async throws {
        let harness = try makeHarness()

        try await changeDuringSync(harness) { $0.preferences.eventReminderLead = lead }
        try await waitForTheChangesWrite(harness)

        let held = "kanonavi.reminder.event.s01.tenMinutes"
        #expect(harness.center.addedIDs.first == held)
        #expect(Set(harness.center.addedIDs.dropFirst()) == Self.reminderIDs(lead: lead))
        #expect(Set(harness.center.pendingIDs) == Self.reminderIDs(lead: lead))
    }

    /// A background check with two new posts to alert about and two streams
    /// to remind of, waiting at `point` while notifications are turned off.
    /// It returns what the check posted or scheduled.
    private func turnOffDuringBackgroundCheck(at point: CheckpointPause.Point) async throws -> [String] {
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
            events: [
                NotificationFixtures.streamJSON(id: "a", startsAt: start),
                NotificationFixtures.streamJSON(id: "b", startsAt: start.addingTimeInterval(60)),
            ],
            revision: 900
        )
        let calendar = try NotificationFixtures.calendarPageData()
        let transport = StubNotificationTransport { request in
            let isCalendar = request.url?.path.contains("/calendar") == true
            return TransportResponse(data: isCalendar ? calendar : dashboard, statusCode: 200)
        }
        let client = try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: MemoryResponseCache()
        )
        let pause = CheckpointPause(at: point)
        let center = PausingNotificationCenterClient(pause: pause, pendingIDs: [])
        let controller = NotificationController(
            client: client,
            calendar: CalendarReader(client: client),
            stateStore: PausingNotificationStateStore(
                pause: pause,
                baseline: NotificationBaseline(
                    establishedAt: Date().addingTimeInterval(-60 * 60), lastRevision: 899)),
            preferencesStore: preferencesStore,
            center: center,
            backgroundScheduler: MockBackgroundRefreshScheduler(),
            defaults: defaults
        )

        let check = Task { await controller.performBackgroundRefresh() }
        try await pause.arrived()
        await controller.setMasterEnabled(false)
        await pause.resume()
        await check.value
        return center.addedIDs
    }

    @Test func turningNotificationsOffBeforeTheAlertsPostsNone() async throws {
        #expect(try await turnOffDuringBackgroundCheck(at: .baselineSave).isEmpty)
    }

    @Test func turningNotificationsOffWhileAnAlertIsPostedPostsNoMore() async throws {
        #expect(try await turnOffDuringBackgroundCheck(at: .alert) == ["kanonavi.post.first"])
    }

    @Test func turningNotificationsOffWhileAReminderIsScheduledSchedulesNoMore() async throws {
        let added = try await turnOffDuringBackgroundCheck(at: .reminder)
        #expect(
            added == ["kanonavi.post.first", "kanonavi.post.second", "kanonavi.reminder.event.a.tenMinutes"])
    }
}
