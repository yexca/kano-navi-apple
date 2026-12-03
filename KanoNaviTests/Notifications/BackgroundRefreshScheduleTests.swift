import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// The background check stays queued while anything needs it, timed reminders
/// as much as immediate alerts, and is cancelled once nothing does.
@MainActor
struct BackgroundRefreshScheduleTests {
    enum Setting: String, CaseIterable, CustomTestStringConvertible {
        case remindersOnly
        case alertsOnly
        case everythingOff
        case notificationsOff

        var testDescription: String { rawValue }

        var needsBackgroundCheck: Bool {
            self == .remindersOnly || self == .alertsOnly
        }

        var preferences: NotificationPreferences {
            let noAlerts = NotificationPreferences(
                isEnabled: true,
                notifyLiveNow: false,
                posts: PostNotificationSettings(ownXPosts: false, bilibiliPosts: false, promotedPosts: false),
                videos: VideoNotificationSettings(works: false, shorts: false, archives: false),
                schedule: ScheduleNotificationSettings(newEvents: false, cancellationsAndChanges: false)
            )
            switch self {
            case .remindersOnly:
                return noAlerts
            case .alertsOnly:
                var preferences = NotificationPreferences(isEnabled: true)
                preferences.eventReminderLead = .off
                preferences.notifySaleOpens = false
                preferences.saleCloseLead = .off
                return preferences
            case .everythingOff:
                var preferences = noAlerts
                preferences.eventReminderLead = .off
                preferences.notifySaleOpens = false
                preferences.saleCloseLead = .off
                return preferences
            case .notificationsOff:
                return NotificationPreferences(isEnabled: false)
            }
        }
    }

    private struct Harness {
        let controller: NotificationController
        let scheduler: MockBackgroundRefreshScheduler
    }

    /// A controller whose preferences are saved before it starts, so no
    /// preference sync runs alongside the test.
    private func makeHarness(_ setting: Setting) throws -> Harness {
        let suiteName = "com.yexca.kanonavi.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        let preferencesStore = NotificationPreferencesStore(defaults: defaults)
        preferencesStore.save(setting.preferences)

        let dashboardData = try NotificationFixtures.dashboardData(revision: 1)
        let calendarData = try NotificationFixtures.calendarPageData()
        let transport = StubNotificationTransport { request in
            let isCalendar = request.url?.path.contains("/calendar") ?? false
            return TransportResponse(data: isCalendar ? calendarData : dashboardData, statusCode: 200)
        }
        let client = try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: MemoryResponseCache()
        )
        let scheduler = MockBackgroundRefreshScheduler()
        let controller = NotificationController(
            client: client,
            calendar: CalendarReader(client: client),
            stateStore: MemoryNotificationStateStore(),
            preferencesStore: preferencesStore,
            center: MockUserNotificationCenterClient(status: .authorized),
            backgroundScheduler: scheduler,
            defaults: defaults
        )
        return Harness(controller: controller, scheduler: scheduler)
    }

    /// Queuing runs in a task of its own here, so only the cancellation is
    /// checked.
    @Test(arguments: Setting.allCases)
    func registrationFollowsWhatNeedsTheCheck(_ setting: Setting) async throws {
        let harness = try makeHarness(setting)

        await harness.controller.refreshSystemStatus()

        #expect(harness.scheduler.cancelledCount == (setting.needsBackgroundCheck ? 0 : 1))
    }

    @Test(arguments: Setting.allCases)
    func leavingTheAppQueuesTheCheckWhenNeeded(_ setting: Setting) async throws {
        let harness = try makeHarness(setting)
        await harness.controller.observeForegroundSnapshot(try NotificationFixtures.dashboard(revision: 1))

        await harness.controller.handleDidEnterBackground()

        #expect(harness.scheduler.scheduledCount == (setting.needsBackgroundCheck ? 1 : 0))
        #expect(harness.scheduler.cancelledCount == (setting.needsBackgroundCheck ? 0 : 1))
    }

    @Test(arguments: Setting.allCases)
    func backgroundCheckQueuesTheNextWhenNeeded(_ setting: Setting) async throws {
        let harness = try makeHarness(setting)

        await harness.controller.performBackgroundRefresh()

        #expect(harness.scheduler.scheduledCount == (setting.needsBackgroundCheck ? 1 : 0))
        #expect(harness.scheduler.cancelledCount == (setting.needsBackgroundCheck ? 0 : 1))
    }
}
