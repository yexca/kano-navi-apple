#if DEBUG
    import Foundation
    import KanoNaviCore
    import os

    /// How an automated test runs the app. Debug builds only: Release builds
    /// compile this file out, so they read the configured server with no test
    /// hooks at all.
    ///
    /// - The app that hosts the unit tests (`TEST_HOST`) draws no screens, so
    ///   it starts no dashboard refresh, notification sync or background
    ///   scheduling. Its session reads servers at `example.invalid` through a
    ///   transport that stops the run at the first request.
    /// - A UI test launches the app with ``environmentKey`` set to
    ///   ``uiTestValue``. The app reads servers at `example.invalid` whose
    ///   responses are recorded fixtures served inside the app, keeps
    ///   responses in memory, and starts with no saved settings.
    ///
    /// Either way every request, the check of a server being added included,
    /// is checked against the reserved domains and logged under the
    /// `test-launch` category.
    nonisolated enum TestLaunch: Equatable {
        case unitTestHost
        case uiTest

        /// The launch environment key a UI test sets.
        static let environmentKey = "KANO_NAVI_TEST_LAUNCH"
        static let uiTestValue = "ui-test"

        /// How this process runs, or `nil` when no test runs it.
        static let current = TestLaunch(environment: ProcessInfo.processInfo.environment)

        /// XCTest names its configuration in the environment of the app that
        /// hosts a test bundle; an app a UI test launches gets only the
        /// environment the test sets.
        init?(environment: [String: String]) {
            if environment[Self.environmentKey] == Self.uiTestValue {
                self = .uiTest
            } else if environment["XCTestConfigurationFilePath"] != nil
                || environment["XCTestBundlePath"] != nil
            {
                self = .unitTestHost
            } else {
                return nil
            }
        }

        /// Whether the app draws its windows' screens. The unit-test host
        /// draws none, so nothing a screen starts runs during unit tests.
        var drawsScreens: Bool {
            self == .uiTest
        }

        fileprivate static let logger = Logger(
            subsystem: Bundle.main.bundleIdentifier ?? "com.yexca.kanonavi", category: "test-launch")

        /// A session on reserved servers, with no saved servers, responses or
        /// notification state of the person's.
        @MainActor
        func makeSession() -> AppSession {
            let suiteName = "com.yexca.kanonavi.test-launch"
            let defaults = UserDefaults(suiteName: suiteName) ?? .standard
            defaults.removePersistentDomain(forName: suiteName)
            if self == .uiTest, let bundleID = Bundle.main.bundleIdentifier {
                // Screens read their settings from the standard defaults.
                UserDefaults.standard.removePersistentDomain(forName: bundleID)
            }
            Self.logger.notice("Test launch \(String(describing: self), privacy: .public)")

            let configuration: AppConfiguration
            do {
                configuration = try AppConfiguration(infoDictionary: [
                    AppConfiguration.apiBaseURLKey: "https://jp.example.invalid",
                    AppConfiguration.mainlandAPIBaseURLKey: "https://cn.example.invalid",
                ])
            } catch {
                fatalError("Invalid test configuration: \(error)")
            }
            let launch = self
            return AppSession(
                configuration: configuration,
                store: ServerListStore(defaults: defaults),
                makeNotifications: { services in
                    NotificationController(
                        client: services.client, calendar: services.calendar,
                        stateStore: MemoryNotificationStateStore(),
                        preferencesStore: NotificationPreferencesStore(
                            defaults: launch == .uiTest ? .standard : defaults))
                },
                makeServices: { server in
                    let client = APIClient(
                        server: server, transport: TestLaunchTransport(launch: launch),
                        cache: MemoryResponseCache())
                    return AppServices(
                        client: client, calendar: CalendarReader(client: client),
                        revisions: IdleRevisionStream())
                },
                checkTransport: TestLaunchTransport(launch: launch)
            )
        }

        /// Whether `url` names a host under a domain reserved for tests.
        static func isReserved(_ url: URL?) -> Bool {
            guard let host = url?.host()?.lowercased() else { return false }
            return ["example.com", "example.org", "invalid"].contains { domain in
                host == domain || host.hasSuffix("." + domain)
            }
        }
    }

    /// Answers a test launch's requests inside the app; nothing reaches the
    /// network.
    private nonisolated struct TestLaunchTransport: APITransport {
        let launch: TestLaunch

        func send(_ request: URLRequest) async throws -> TransportResponse {
            let url = request.url
            let address = url?.absoluteString ?? "nil"
            precondition(TestLaunch.isReserved(url), "A test launch asked for \(address)")
            switch launch {
            case .unitTestHost:
                TestLaunch.logger.fault("Unit-test host asked for \(address, privacy: .public)")
                assertionFailure("The unit-test host sends no requests; it asked for \(address)")
                throw URLError(.notConnectedToInternet)
            case .uiTest:
                let response = TestLaunchFixtures.response(for: url?.path() ?? "", now: .now)
                TestLaunch.logger.notice(
                    "Served \(response.statusCode) for \(address, privacy: .public)")
                return response
            }
        }
    }

    /// A revision stream that stays open and sends nothing until it is
    /// cancelled.
    private nonisolated struct IdleRevisionStream: RevisionStreamSource {
        func connect() -> AsyncThrowingStream<RevisionStreamMessage, any Error> {
            AsyncThrowingStream { _ in }
        }
    }

    /// Responses recorded from the service, with synthetic records and their
    /// times moved to the launch, so the board always shows an upcoming
    /// stream. Any other path is answered 404.
    nonisolated enum TestLaunchFixtures {
        /// The title of the stream the Now tab's spotlight shows.
        static let streamTitle = "Fixture Stream"

        static func response(for path: String, now: Date) -> TransportResponse {
            let body: String
            switch path {
            case "/api/dashboard":
                body = dashboard(now: now)
            case "/api/dashboard/revision":
                body = #"{"revision":1,"changed":false}"#
            default:
                return TransportResponse(data: Data(), statusCode: 404)
            }
            return TransportResponse(
                data: Data(body.utf8), statusCode: 200, headers: ["Content-Type": "application/json"])
        }

        private static func dashboard(now: Date) -> String {
            let fetched = instant(now)
            let starts = now.addingTimeInterval(26 * 60 * 60)
            let startsAt = instant(starts)
            let startsOn = japanDay(starts)
            let posted = instant(now.addingTimeInterval(-60 * 60))
            let today = japanDay(now)
            let windowEnd = japanDay(now.addingTimeInterval(7 * 24 * 60 * 60))
            return """
                {
                  "profile": {"displayName":"Kano","romanizedName":"Kano","bio":"Bio","avatarUrl":null,"bannerUrl":null,"xUrl":"https://example.com/x","youtubeUrl":"https://example.com/youtube"},
                  "liveNow": null,
                  "accountAvatars": {},
                  "projection": {"version":1,"nextTransitionAt":"\(startsAt)","focus":{"eventIds":["event-1"],"videoIds":[]},"spotlight":{"mode":"next","eventId":"event-1","videoId":null,"liveNow":false,"isLive":false,"membersChip":false,"companionVideoId":null},"sales":[],"shelf":{"leadId":null,"leadIsFeatured":false,"reservations":[],"works":[],"archives":[],"shorts":[]}},
                  "summary":{"nextEvent":null,"nextStream":null,"latestVideo":null,"latestPost":null,"counts":{"posts":1,"upcomingEvents":1,"videos":0}},
                  "posts":[{"id":"post-1","source":"x","accountHandle":"synthetic","accountUrl":"https://example.com/account","publishedAt":"\(posted)","text":"Fixture post","url":"https://example.com/post","media":[],"mediaUrl":null,"mediaStatus":"none","translations":{},"sourceLanguage":"en"}],
                  "events":[{"id":"event-1","source":"x","platform":"youtube","title":"\(streamTitle)","detail":null,"startsOn":"\(startsOn)","startsAt":"\(startsAt)","endsAt":null,"endsOn":null,"timezone":"Asia/Tokyo","timePrecision":"exact","status":"scheduled","eventType":"stream","tag":"live","url":"https://example.com/event","provenance":"automatic","manualLocked":false,"isUpcoming":true,"cancellationStatus":"none","liveStatus":"upcoming","platforms":["youtube"],"links":[{"platform":"youtube","url":"https://example.com/watch","liveStatus":"upcoming"}],"view":{"state":"upcoming","typeCode":"stream","activityCode":"live","activityContext":"stream","isWork":false,"calendarEntries":[{"saleMark":null,"startsOn":"\(startsOn)","startsAt":"\(startsAt)","timePrecision":"exact"}]}}],
                  "videos":[],
                  "focus":null,
                  "timeline":[],
                  "resources":[],
                  "assets":[],
                  "scheduleImages":[],
                  "meta":{"fetchedAt":"\(fetched)","sourceFetchedAt":{"x":"\(fetched)","youtube":null,"bilibili":null,"shop":null},"lastSync":{"status":"ok","startedAt":"\(fetched)","finishedAt":"\(fetched)"},"postWindowDays":7,"xAccounts":["synthetic"],"bilibiliAccounts":[],"featuredVideoId":null,"eventWindow":{"from":"\(today)","to":"\(windowEnd)","paginated":false},"revision":1}
                }
                """
        }

        private static func instant(_ date: Date) -> String {
            date.formatted(.iso8601)
        }

        private static func japanDay(_ date: Date) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Asia/Tokyo") ?? .gmt
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
        }
    }
#endif
