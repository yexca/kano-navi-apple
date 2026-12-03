import Foundation
import KanoNaviCore
import Observation
import UserNotifications
import os

#if os(iOS)
    import UIKit
#endif

/// Coordinates local notification permissions, preference changes, foreground
/// baseline synchronization, calendar reminders, and background app refresh.
@Observable
final class NotificationController {
    private static let reminderIDPrefix = "kanonavi.reminder."
    private static let backgroundRefreshInterval: TimeInterval = 15 * 60
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.yexca.kanonavi",
        category: "notifications"
    )

    var preferences: NotificationPreferences {
        didSet {
            guard preferences != oldValue else { return }
            preferencesStore.save(preferences)
            schedulePreferenceSync()
        }
    }

    private(set) var authorizationState: NotificationAuthorizationState = .notDetermined
    private(set) var isBackgroundRefreshAvailable = true

    private var client: APIClient
    private var calendar: CalendarReader
    private let stateStore: any NotificationStateStore
    private let preferencesStore: NotificationPreferencesStore
    private let center: any UserNotificationCenterClient
    private let backgroundScheduler: any BackgroundRefreshScheduler
    private let defaults: UserDefaults

    @ObservationIgnored private var latestDashboard: DashboardRead?
    @ObservationIgnored private var latestCalendar: ScheduleEventRead?
    @ObservationIgnored private var preferenceSyncTask: Task<Void, Never>?
    /// The 14-day calendar read now running, shared by every caller that asks
    /// for the same dashboard revision.
    @ObservationIgnored private var calendarRead: CalendarRead?
    /// The last queued write of the diff baseline: a save, or the drop after
    /// a server switch. Writes run in the order they were queued, so a save
    /// that was running when the server changed cannot outlive the drop.
    @ObservationIgnored private var baselineWrite: Task<Void, Never>?
    /// The last queued change to the pending reminders: a sync or a clear.
    /// Changes run in the order they were queued, so a clear reads the
    /// pending requests only after an earlier sync has stopped adding.
    @ObservationIgnored private var reminderWrite: Task<Void, Never>?
    /// Counts server switches, so work begun on one server can tell that
    /// another has been selected.
    @ObservationIgnored private var serviceGeneration = 0
    /// Counts foreground snapshots so a reminder plan built from an older
    /// snapshot's calendar read is dropped once a newer snapshot arrived.
    @ObservationIgnored private var snapshotGeneration = 0
    #if DEBUG
        @ObservationIgnored private var isDebugBackgroundCheckArmed = false
    #endif

    private struct DashboardRead {
        let dashboard: Dashboard
        /// When the service sent `dashboard`; see `ScheduleEventRead.readAt`.
        let readAt: Date
    }

    private struct CalendarRead {
        let revision: Int?
        let task: Task<WidgetCalendarResult?, Never>
    }

    init(
        client: APIClient,
        calendar: CalendarReader,
        stateStore: any NotificationStateStore = FileNotificationStateStore(),
        preferencesStore: NotificationPreferencesStore = NotificationPreferencesStore(),
        center: any UserNotificationCenterClient = SystemUserNotificationCenterClient(),
        backgroundScheduler: any BackgroundRefreshScheduler = SystemBackgroundRefreshScheduler(),
        defaults: UserDefaults = .standard
    ) {
        self.client = client
        self.calendar = calendar
        self.stateStore = stateStore
        self.preferencesStore = preferencesStore
        self.center = center
        self.backgroundScheduler = backgroundScheduler
        self.defaults = defaults
        self.preferences = preferencesStore.load()
        backgroundScheduler.setRefreshHandler { [weak self] in
            await self?.performBackgroundRefresh()
        }
    }

    var backgroundTaskIdentifier: String {
        backgroundScheduler.taskIdentifier
    }

    func refreshSystemStatus() async {
        authorizationState = await center.authorizationState()
        #if os(iOS)
            isBackgroundRefreshAvailable = UIApplication.shared.backgroundRefreshStatus == .available
        #endif
        updateBackgroundRefreshRegistration()
    }

    /// Toggles the master switch, requesting OS notification permission on the
    /// first enable if needed.
    func setMasterEnabled(_ enabled: Bool) async {
        guard enabled else {
            preferences.isEnabled = false
            return
        }

        authorizationState = await center.authorizationState()
        if authorizationState == .notDetermined {
            let granted = (try? await center.requestAuthorization()) ?? false
            authorizationState = await center.authorizationState()
            guard granted || authorizationState.canDeliverNotifications else {
                preferences.isEnabled = false
                return
            }
        } else if !authorizationState.canDeliverNotifications {
            // Keep the switch off while denied so the UI reflects real delivery state
            // and presents the "Open Settings" guidance.
            preferences.isEnabled = false
            return
        }

        preferences.isEnabled = true
    }

    /// Synchronizes the diff baseline from a foreground snapshot without showing
    /// duplicate immediate banners, and refreshes scheduled reminders.
    ///
    /// While notifications are on, the 14-day calendar is read from the service
    /// for each snapshot, so an entry added since the last read gets its
    /// reminder. The cached calendar stands in while that read runs and when it
    /// fails. Snapshots of one revision share a read, and a snapshot whose read
    /// finishes after a newer snapshot arrived is dropped.
    func observeForegroundSnapshot(_ dashboard: Dashboard, interfaceLocale: Locale = .current) async {
        let service = serviceGeneration
        let observedAt = Date()
        latestDashboard = DashboardRead(dashboard: dashboard, readAt: observedAt)
        snapshotGeneration += 1
        let generation = snapshotGeneration
        // Start or join the read before the first suspension so concurrent
        // snapshots of one revision share it.
        let read = preferences.isEnabled ? calendarReadTask(revision: dashboard.meta.revision) : nil

        // A snapshot restored from the cache is as old as its saved copy.
        let savedAt = await client.cachedFetchedAt(DashboardRequest(days: 7))
        guard generation == snapshotGeneration else { return }
        let current = DashboardRead(dashboard: dashboard, readAt: min(observedAt, savedAt ?? observedAt))
        latestDashboard = current

        if read == nil || isCalendarEmpty, let cached = await cachedCalendar() {
            guard generation == snapshotGeneration else { return }
            latestCalendar = cached
        }
        if let read, let fresh = await finishCalendarRead(read) {
            guard generation == snapshotGeneration else { return }
            latestCalendar = fresh
        }
        guard generation == snapshotGeneration else { return }

        await finishServiceSwitch()
        let existing = await stateStore.load()
        // A server switch while the baseline was read makes this snapshot
        // another server's.
        guard generation == snapshotGeneration else { return }
        let planned = preferences
        let evaluation = NotificationPlanner.evaluate(
            dashboard: dashboard,
            events: knownEvents(current),
            baseline: existing,
            preferences: planned,
            now: Date(),
            emitImmediate: false
        )
        await saveBaseline(evaluation.baseline)

        authorizationState = await center.authorizationState()
        if preferences.isEnabled, authorizationState.canDeliverNotifications {
            await syncPendingReminders(
                evaluation.reminders,
                plannedWith: planned,
                startedOn: service,
                contentLanguage: currentContentLanguage,
                interfaceLocale: interfaceLocale
            )
        }
    }

    /// Reads another server from now on. What was known of the last server
    /// is dropped, along with the saved diff baseline, so a background check
    /// before the new server's first snapshot does not alert about the
    /// difference between the two servers. Scheduled reminders stay until
    /// the new server's first snapshot replans them.
    func switchService(client: APIClient, calendar: CalendarReader) {
        self.client = client
        self.calendar = calendar
        calendarRead?.task.cancel()
        calendarRead = nil
        latestDashboard = nil
        latestCalendar = nil
        snapshotGeneration += 1
        serviceGeneration += 1
        queueBaselineWrite { await $0.clear() }
    }

    /// Waits until the baseline of a server switched away from is dropped.
    func finishServiceSwitch() async {
        await baselineWrite?.value
    }

    /// Rebuilds timed reminders from a fresh read of the 14-day calendar, when
    /// the app returns to the foreground or enters the background. Does nothing
    /// before the first dashboard snapshot, which plans reminders itself.
    func refreshReminders(interfaceLocale: Locale = .current) async {
        guard preferences.isEnabled, let known = latestDashboard else { return }
        let service = serviceGeneration
        let generation = snapshotGeneration
        let read = calendarReadTask(revision: known.dashboard.meta.revision)
        if let fresh = await finishCalendarRead(read) {
            guard generation == snapshotGeneration else { return }
            latestCalendar = fresh
        }
        guard generation == snapshotGeneration else { return }

        authorizationState = await center.authorizationState()
        guard preferences.isEnabled, authorizationState.canDeliverNotifications else { return }
        await syncFromKnownEvents(
            startedOn: service, interfaceLocale: interfaceLocale, readsMissingCalendar: false)
    }

    /// Rebuilds scheduled local reminders when the content or interface language changes.
    func handleLanguageChange(interfaceLocale: Locale = .current) async {
        guard preferences.isEnabled else { return }
        await syncFromKnownEvents(startedOn: serviceGeneration, interfaceLocale: interfaceLocale)
    }

    /// Called when the scene enters the background: rebuilds timed reminders
    /// from the fresh calendar, then queues the next `BGAppRefreshTask`
    /// while immediate alerts or timed reminders need the background check.
    func handleDidEnterBackground(interfaceLocale: Locale = .current) async {
        #if DEBUG
            startArmedDebugBackgroundCheck()
        #endif
        await withBackgroundExecution(named: "Rebuild reminders") {
            await refreshReminders(interfaceLocale: interfaceLocale)
            guard preferences.needsBackgroundCheck, authorizationState.canDeliverNotifications else {
                backgroundScheduler.cancelRefresh()
                return
            }
            await backgroundScheduler.scheduleNextRefresh(after: Self.backgroundRefreshInterval)
        }
    }

    /// Executes one background app refresh cycle: fetches the latest dashboard
    /// and 14-day calendar, diffs against the persisted baseline, posts matching
    /// local notifications, and updates scheduled reminders. Each step is logged
    /// under the "notifications" category for Console.
    ///
    /// A check that another server was selected during writes nothing more:
    /// its dashboard, calendar, baseline, alerts and reminders belong to the
    /// server it started on.
    func performBackgroundRefresh() async {
        let logger = Self.logger
        let service = serviceGeneration
        authorizationState = await center.authorizationState()
        guard preferences.isEnabled, authorizationState.canDeliverNotifications else {
            logger.info("Background check skipped: notifications are off or not authorized")
            backgroundScheduler.cancelRefresh()
            return
        }

        if preferences.needsBackgroundCheck {
            await backgroundScheduler.scheduleNextRefresh(after: Self.backgroundRefreshInterval)
        } else {
            backgroundScheduler.cancelRefresh()
        }

        guard !Task.isCancelled, service == serviceGeneration else { return }

        do {
            let dashboard = try await client.dashboard(days: 7)
            logger.info(
                "Background check fetched dashboard revision \(dashboard.meta.revision, privacy: .public)"
            )
            guard !Task.isCancelled, service == serviceGeneration else { return }
            let current = DashboardRead(dashboard: dashboard, readAt: Date())
            latestDashboard = current
            do {
                let range = try await calendar.widgetRange()
                guard service == serviceGeneration else { return }
                latestCalendar = Self.eventRead(range)
                logger.info(
                    "Background check read \(range.events.count, privacy: .public) calendar events (cached: \(range.isStale, privacy: .public))"
                )
            } catch {
                logger.error(
                    "Background check calendar read failed: \(String(describing: error), privacy: .public)"
                )
            }
            guard !Task.isCancelled, service == serviceGeneration else { return }

            await finishServiceSwitch()
            let baseline = await stateStore.load()
            guard service == serviceGeneration else { return }
            let planned = preferences
            let evaluation = NotificationPlanner.evaluate(
                dashboard: dashboard,
                events: knownEvents(current),
                baseline: baseline,
                preferences: planned,
                now: Date(),
                emitImmediate: true
            )
            await saveBaseline(evaluation.baseline)
            guard service == serviceGeneration else { return }
            logger.info(
                "Background check found \(evaluation.immediate.count, privacy: .public) immediate alerts (baseline existed: \(baseline != nil, privacy: .public))"
            )

            let language = currentContentLanguage
            let locale = Locale.current
            for item in evaluation.immediate {
                // Turning notifications off stops the alerts not yet posted.
                guard preferences.isEnabled else { return }
                let payload = NotificationCopyFormatter.format(
                    item,
                    contentLanguage: language,
                    interfaceLocale: locale
                )
                do {
                    try await center.add(payload)
                } catch {
                    logger.error(
                        "Background check could not post \(payload.id, privacy: .public): \(String(describing: error), privacy: .public)"
                    )
                }
                guard service == serviceGeneration else { return }
            }

            await syncPendingReminders(
                evaluation.reminders,
                plannedWith: planned,
                startedOn: service,
                contentLanguage: language,
                interfaceLocale: locale
            )
            logger.info(
                "Background check scheduled \(evaluation.reminders.count, privacy: .public) reminders"
            )
        } catch {
            logger.error(
                "Background check dashboard fetch failed: \(String(describing: error), privacy: .public)"
            )
        }
    }

    #if DEBUG
        /// Arms one run of `performBackgroundRefresh()` about five seconds after
        /// the app next enters the background, so a tester can watch its banners.
        func armDebugBackgroundCheck() {
            isDebugBackgroundCheckArmed = true
            Self.logger.info("Debug background check armed")
        }

        private func startArmedDebugBackgroundCheck() {
            guard isDebugBackgroundCheckArmed else { return }
            isDebugBackgroundCheckArmed = false
            Task {
                await withBackgroundExecution(named: "Debug background check") {
                    try? await Task.sleep(for: .seconds(5))
                    Self.logger.info("Debug background check running")
                    await performBackgroundRefresh()
                }
            }
        }
    #endif

    // MARK: - Internal Helpers

    private var currentContentLanguage: ContentLanguage {
        guard let raw = defaults.string(forKey: AppSettings.contentLanguageKey),
            let language = ContentLanguage(rawValue: raw)
        else {
            return .system
        }
        return language
    }

    private func schedulePreferenceSync() {
        preferenceSyncTask?.cancel()
        preferenceSyncTask = Task { [weak self] in
            guard let self else { return }
            await self.applyPreferenceChanges()
        }
    }

    private func applyPreferenceChanges() async {
        let service = serviceGeneration
        authorizationState = await center.authorizationState()
        updateBackgroundRefreshRegistration()

        guard preferences.isEnabled, authorizationState.canDeliverNotifications else {
            await clearPendingReminders()
            return
        }

        await syncFromKnownEvents(startedOn: service, interfaceLocale: .current)
    }

    private func updateBackgroundRefreshRegistration() {
        if preferences.needsBackgroundCheck, authorizationState.canDeliverNotifications {
            Task { [backgroundScheduler] in
                await backgroundScheduler.scheduleNextRefresh(after: Self.backgroundRefreshInterval)
            }
        } else {
            backgroundScheduler.cancelRefresh()
        }
    }

    /// Starts a read of the 14-day calendar, or returns the one already running
    /// for the same dashboard revision. A running read for another revision is
    /// cancelled, since its caller's snapshot is out of date.
    private func calendarReadTask(revision: Int?) -> Task<WidgetCalendarResult?, Never> {
        if let running = calendarRead, running.revision == revision {
            return running.task
        }
        calendarRead?.task.cancel()
        let calendar = calendar
        let task = Task { try? await calendar.widgetRange() }
        calendarRead = CalendarRead(revision: revision, task: task)
        return task
    }

    /// The entries of a finished calendar read, or `nil` when the service and
    /// the cache both failed.
    private func finishCalendarRead(_ task: Task<WidgetCalendarResult?, Never>) async -> ScheduleEventRead? {
        let result = await task.value
        if calendarRead?.task == task {
            calendarRead = nil
        }
        return result.map(Self.eventRead)
    }

    private func cachedCalendar() async -> ScheduleEventRead? {
        let today = JapanDate.today
        guard let cached = await calendar.cachedResult(from: today, to: today.addingDays(13)) else {
            return nil
        }
        return ScheduleEventRead(events: cached.page.events, readAt: cached.fetchedAt)
    }

    /// The entries of a calendar range. One served from the cache keeps the
    /// time its pages were saved, so it does not pass for a newer read.
    private static func eventRead(_ range: WidgetCalendarResult) -> ScheduleEventRead {
        ScheduleEventRead(events: range.events, readAt: range.fetchedAt ?? .distantPast)
    }

    private var isCalendarEmpty: Bool {
        latestCalendar?.events.isEmpty ?? true
    }

    /// The entries known from a dashboard and the latest calendar.
    private func knownEvents(_ read: DashboardRead?) -> [ScheduleEvent] {
        guard let read else { return latestCalendar?.events ?? [] }
        return NotificationPlanner.mergeEvents(
            dashboard: ScheduleEventRead(events: read.dashboard.events, readAt: read.readAt),
            calendar: latestCalendar
        )
    }

    /// Queues a write of the baseline after those already queued.
    @discardableResult
    private func queueBaselineWrite(
        _ write: @escaping @Sendable (any NotificationStateStore) async -> Void
    ) -> Task<Void, Never> {
        let previous = baselineWrite
        let task = Task { [stateStore] in
            await previous?.value
            await write(stateStore)
        }
        baselineWrite = task
        return task
    }

    private func saveBaseline(_ baseline: NotificationBaseline) async {
        await queueBaselineWrite { await $0.save(baseline) }.value
    }

    /// Plans reminders from the latest dashboard and calendar events.
    /// `readsMissingCalendar` reads the calendar first when none is known yet.
    ///
    /// `service` is the server generation the caller started on. Once
    /// another server is selected, the sync keeps nothing it read and
    /// changes no reminder: the new server's first snapshot plans them.
    private func syncFromKnownEvents(
        startedOn service: Int, interfaceLocale: Locale, readsMissingCalendar: Bool = true
    ) async {
        guard service == serviceGeneration else { return }
        if readsMissingCalendar, isCalendarEmpty {
            let range = try? await calendar.widgetRange(today: JapanDate.today)
            guard service == serviceGeneration else { return }
            if let range {
                latestCalendar = Self.eventRead(range)
            }
        }
        if latestDashboard?.dashboard.events.isEmpty ?? true {
            // Read the time first: a copy saved in between only makes the
            // dashboard count as older than it is.
            let savedAt = await client.cachedFetchedAt(DashboardRequest(days: 7))
            guard service == serviceGeneration else { return }
            if let savedAt, let cached = await client.cached(DashboardRequest(days: 7)) {
                guard service == serviceGeneration else { return }
                latestDashboard = DashboardRead(dashboard: cached, readAt: savedAt)
            }
        }

        let planned = preferences
        let reminders = NotificationPlanner.planReminders(
            events: knownEvents(latestDashboard),
            preferences: planned,
            now: Date()
        )
        await syncPendingReminders(
            reminders,
            plannedWith: planned,
            startedOn: service,
            contentLanguage: currentContentLanguage,
            interfaceLocale: interfaceLocale
        )
    }

    /// Runs `work` under a UIKit background task so it can finish after the
    /// app leaves the screen. A Mac app keeps running without a window, so
    /// there `work` simply runs.
    private func withBackgroundExecution(named name: String, _ work: () async -> Void) async {
        #if os(iOS)
            let execution = BackgroundExecution()
            execution.begin(named: name)
            await work()
            execution.end()
        #else
            await work()
        #endif
    }

    /// Removes every pending reminder, after the changes queued before.
    private func clearPendingReminders() async {
        await queueReminderWrite { [center] in
            let existing = await center.pendingRequestIdentifiers()
                .filter { $0.hasPrefix(Self.reminderIDPrefix) }
            center.removePendingRequests(withIdentifiers: existing)
        }
    }

    /// Replaces the pending reminders with `reminders`, planned with the
    /// preferences `planned` from what was read on the server generation
    /// `service`, after the changes queued before.
    ///
    /// The change stops as soon as the preferences differ from `planned`,
    /// such as when notifications or a kind of reminder are turned off: the
    /// change of preferences queues its own sync or clear, which runs after
    /// this one and so finds every request this one added. It also stops,
    /// or never starts, once another server than `service` is selected,
    /// whose first snapshot replans the reminders, and when the caller is
    /// cancelled.
    private func syncPendingReminders(
        _ reminders: [ScheduledReminder],
        plannedWith planned: NotificationPreferences,
        startedOn service: Int,
        contentLanguage: ContentLanguage,
        interfaceLocale: Locale
    ) async {
        await queueReminderWrite { [self] in
            guard isPlanCurrent(service: service, planned: planned) else { return }
            let existing = await center.pendingRequestIdentifiers()
                .filter { $0.hasPrefix(Self.reminderIDPrefix) }
            guard isPlanCurrent(service: service, planned: planned) else { return }
            let desiredIDs = Set(reminders.map(\.id))
            let obsolete = existing.filter { !desiredIDs.contains($0) }
            center.removePendingRequests(withIdentifiers: obsolete)

            for reminder in reminders {
                guard isPlanCurrent(service: service, planned: planned) else { return }
                let payload = NotificationCopyFormatter.format(
                    reminder,
                    contentLanguage: contentLanguage,
                    interfaceLocale: interfaceLocale
                )
                try? await center.add(payload)
            }
        }
    }

    /// Whether a sync planned on `service` with `planned` still applies.
    private func isPlanCurrent(service: Int, planned: NotificationPreferences) -> Bool {
        !Task.isCancelled && service == serviceGeneration && preferences == planned
    }

    /// Runs `write` once the reminder changes queued before it have finished,
    /// and waits for it. Cancelling the caller cancels `write`.
    private func queueReminderWrite(_ write: @escaping @MainActor @Sendable () async -> Void) async {
        let previous = reminderWrite
        let task = Task {
            await previous?.value
            await write()
        }
        reminderWrite = task
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }
}

#if os(iOS)
    /// One UIKit background task, ended once by whichever comes first: the work
    /// finishing or the system's expiration handler.
    private final class BackgroundExecution {
        private var identifier: UIBackgroundTaskIdentifier = .invalid

        func begin(named name: String) {
            identifier = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
                self?.end()
            }
        }

        func end() {
            guard identifier != .invalid else { return }
            UIApplication.shared.endBackgroundTask(identifier)
            identifier = .invalid
        }
    }
#endif
