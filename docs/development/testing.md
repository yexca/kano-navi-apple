# Testing and Validation

All tests use manually authored synthetic records, reserved domains
(`example.com`, `example.org`, `example.invalid`), fixed timestamps, and
stubbed or recorded transports. Tests never call the live Kano Navi API, X,
YouTube, Bilibili, or model providers.

## Validation Commands

The `Makefile` collects the fast local checks and Xcode test entry points. Always
verify schemes and destinations with `xcodebuild -list` when targeting a new
simulator or device.

| Change or task                                       | Command              | Notes                                                             |
| ---------------------------------------------------- | -------------------- | ----------------------------------------------------------------- |
| Fast format, doc-link, tool tests, privacy, boundary, and workflow checks | `make ci-fast` | Runs `format-check`, `docs-check`, `test-checks`, `sensitive-check`, `boundary-check`, `actionlint` |
| Format Swift sources in place                        | `make format`        | Applies `.swift-format` across all Swift targets                  |
| Lint Swift formatting                                | `make format-check`  | `swift format lint --recursive ...`                               |
| Verify Markdown relative links                       | `make docs-check`    | Runs `Tools/check-doc-links.py`                                   |
| Scan for secrets, private paths, and unapproved hosts| `make sensitive-check` | Runs `Tools/check-sensitive.py` against `Tools/privacy-allowlist.json` |
| Check code boundaries                                | `make boundary-check` | Runs `Tools/check-boundaries.py` against `Tools/boundary-allowlist.json`; see [Boundary check](#boundary-check) |
| Unit tests for check tools                           | `make test-checks`   | Runs `Tools/test_checks.py`                                       |
| Lint the GitHub Actions workflows                    | `make actionlint`    | Runs the pinned `actionlint` release with Go; `.github/actionlint.yaml` names the runner labels it does not know |
| Shared package unit tests (`KanoNaviCore` & `Components`) | `make test-package` | `swift test --package-path Packages/KanoNaviKit` in the [test time zone](#test-time-zone) |
| App, widget, unit, and UI tests on iOS Simulator     | `make test-ios`      | `xcodebuild test -project KanoNavi.xcodeproj -scheme KanoNavi ...` on an iPhone |
| App and widget unit tests on iOS Simulator           | `make test-ios-unit` | `KanoNaviTests` and `KanoNaviWidgetsTests` on an iPhone, without the UI tests |
| UI tests on an iPad simulator                        | `make test-ipad`     | `KanoNaviUITests` on an iPad, where the sidebar tests run          |
| App, widget, and unit tests on macOS                 | `make test-mac`      | `xcodebuild test -project KanoNavi.xcodeproj -scheme KanoNaviMac ...` |
| Build both apps and their tests with warnings as errors | `make build-strict` | Runs `build-strict-ios` and `build-strict-mac`: `xcodebuild build-for-testing` for the iOS Simulator and macOS with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`, and the macOS app for every Mac architecture |
| Build the iOS app and its tests once, then run its unit tests | `make ci-ios` | What CI runs for iOS: `build-for-testing` with warnings as errors for `IOS_DESTINATION`, then `test-without-building` of the unit tests one at a time; see [Continuous integration](#continuous-integration) |
| Run the macOS tests that `build-strict-mac` built    | `make ci-mac-test`   | `xcodebuild test-without-building` with the `KanoNaviMac` scheme   |
| Full local validation suite                          | `make check`         | Runs `ci-fast`, `test-package`, `build-strict`, `test-ios`, `test-ipad`, and `test-mac` |
| Release assets                                       | `make release-package` | Runs `Tools/package-release.sh`; see [Release distribution](commit-and-release.md#release-distribution) |

For `Packages/KanoNaviKit` on iOS Simulator specifically, run:

```bash
xcodebuild test -scheme KanoNaviKit-Package -destination 'platform=iOS Simulator,name=iPhone 17e'
```

from `Packages/KanoNaviKit`.

The iPhone and iPad targets name a simulator through `IOS_DESTINATION` and
`IPAD_DESTINATION`; override one for a machine whose simulators differ, for
example `make test-ios-unit IOS_DESTINATION='platform=iOS Simulator,id=<udid>'`.

`make test-mac` needs an unlocked screen: a few tests press and measure what
is on screen through the system's accessibility API, which shows no windows
while the screen is locked. They fail then and say so.

If a first UI-test launch fails with "Busy / preflight", re-run:

```bash
xcodebuild test-without-building -project KanoNavi.xcodeproj -scheme KanoNavi -destination 'platform=iOS Simulator,name=iPhone 17e' -only-testing:KanoNaviUITests
```

## Boundary Check

`Tools/check-boundaries.py` fails when a change crosses a boundary the
[agent guide](../../AGENTS.md) states:

- `KanoNaviCore` imports a module other than `Foundation`,
  `FoundationNetworking`, `Observation`, or `Synchronization`, or
  `KanoNaviComponents` imports `UIKit` or `AppKit`.
- `@unchecked Sendable`, `nonisolated(unsafe)`, or `@preconcurrency` has no
  comment on its line or the line above saying why it is safe.
- A property list, project, xcconfig, or entitlements file holds
  `NSAppTransportSecurity`.
- The project holds a remote Swift package, or a `Package.swift` declares a
  package dependency.
- A Swift file in `KanoNavi/` or `KanoNaviWidgets/` outside
  `KanoNavi/Shared/Platform/` has more `#if os(...)`, `#if canImport(...)`, or
  `#if targetEnvironment(...)` checks than `Tools/boundary-allowlist.json`
  allows it.

Each allowlist entry names a file, its number of platform checks, and the
reason. Entries for platform-only system services (the app entry, background
refresh, the audio session, Lock Screen widget families) stay; entries for
screen-level checks go away as those views move their differences into
platform helpers. The check also fails when a file has fewer checks than its
entry allows, so the entry is lowered or removed in the same change.

## Test Time Zone

Every test run uses `TZ=America/Los_Angeles`, whose date differs from Japan's
for most of the day. The Test action of the `KanoNavi` and `KanoNaviMac`
schemes sets it for the unit tests, both those hosted in the app and those
that run on their own, and `make test-package` sets it for the package tests. A test that expects a Japan
time or date therefore fails when the code reads the device's zone instead of
`Asia/Tokyo`, on any machine and in CI. The UI tests' runner gets the zone but
the app it launches does not.

## Continuous Integration

The `CI` workflow (`.github/workflows/ci.yml`) runs its jobs in parallel, the
Apple ones on GitHub's `xcode-27` runner:

- **Plan** (Ubuntu) runs `Tools/ci-plan.py`, which skips the iOS and macOS
  jobs for a pull request that changes only documentation: files under
  `docs/`, and Markdown files outside the folders the apps, their tests, and
  the package build from, `AGENTS.md` guides included. A moved file counts
  under its old path too.
- **Checks and package tests** runs `make ci-fast` and `make test-package`.
- **iOS build and tests** picks an available iPhone simulator of the newest
  iOS runtime, starts booting it, and runs `make ci-ios` with it as
  `IOS_DESTINATION`. The target builds each test target once, for that
  simulator, and runs the unit tests one at a time, since parallel testing
  would first clone and boot another simulator, which takes longer than the
  tests.
- **macOS build and tests** runs `make build-strict-mac`, and in the full
  tier `make ci-mac-test`, which tests that build.
- **Gate** fails unless every job the plan asked for succeeded.

It runs in one of two tiers:

- The **PR tier** runs on every pull request. A new push to the pull request
  cancels its running validation.
- The **full tier** runs on every push to `main`, and on any branch or tag
  started from the Actions page. It runs every job, the macOS tests included.
  Each full-tier run has a concurrency group of its own, so a newer push never
  cancels one and each commit on `main` keeps a concluded result, which a
  [release](commit-and-release.md#publishing-a-release) of that commit
  requires.

The UI tests run in neither tier; run `make test-ios` and `make test-ipad`
locally for changes they cover.

## Test Scope and Layers

Choose the lowest sufficient test layer that protects the contract:

- **Unit and integration tests** use **Swift Testing** (`import Testing`):
  - `KanoNaviCoreTests`: model decoding (`Dashboard`, `ScheduleEvent`, `Video`,
    `Post`, `CalendarPage`, archives), `APIClient` ETag revalidation and error
    mapping, `FileResponseCache`, `CalendarReader`, `DashboardStore` (launch,
    SSE, polling, concurrency), `JapanTime`, `ContentLanguageResolver`,
    `DisplayCodeLabels`, and `NotificationPlanner`.
  - `KanoNaviComponentsTests`: shared strings, event presentation,
    `EventTicketTiming`, `JSTTimeFormat`, and platform logos.
  - `KanoNaviTests`: app-level models and stores (`Now`, `Schedule`, `Posts`,
    `Videos`, `Journey`, `Works`, `LineBlog`, `More`, `Notifications`,
    `DocumentModel`, `MediaImageLoader`, `MediaViewerZoom`, `MonthGrid`).
  - `KanoNaviWidgetsTests`: widget timeline building, schedule selection,
    content language intent handling, deep links, and rendering layouts (Home,
    Lock Screen, Monochrome).
- **UI tests** (`KanoNaviUITests`, iOS/iPadOS only) use **XCTest**: launch
  smoke with the fixture board, tab navigation, iPad sidebar tabs, the wide
  Schedule's month steps and Month mode, Schedule mode switching, and
  notification settings flows. `make test-ios` runs them on an iPhone, where
  the iPad sidebar and wide Schedule tests skip; `make test-ipad` runs them on
  an iPad, where the phone layout's Schedule mode tests skip.

A test that waits for another task to finish polls with `Eventually.wait`
(`KanoNaviCoreTests/Support`), which is bounded by time rather than by a count
of yields or turns, so a busy machine cannot run the wait out before that task
is scheduled.

Do not add tests for prose changes or purely visual styling without an
observable contract or interaction rule.

## Test Launches

Debug builds of the app recognize two ways a test runs them
(`KanoNavi/App/TestLaunch.swift`). Release builds compile that file and every
call to it out, so a Release app has no test hooks.

- **Unit-test host.** `KanoNaviTests` runs inside the app (`TEST_HOST`). The
  app recognizes the XCTest environment variables `XCTestConfigurationFilePath`
  and `XCTestBundlePath` and draws no screens, so it starts no dashboard
  refresh, notification sync, or background scheduling. Its session reads
  servers at `example.invalid` through a transport that stops the run at the
  first request.
- **UI tests.** Every UI test launches the app with
  `XCUIApplication.kanoNavi(language:locale:)`, which sets the launch
  environment value `KANO_NAVI_TEST_LAUNCH=ui-test`. The app then reads
  servers at `jp.example.invalid` and `cn.example.invalid`, whose responses are
  recorded fixtures served inside the app (`TestLaunchFixtures`): the dashboard
  with its times moved to the launch, the revision, and 404 for every other
  path. Responses are kept in memory only, the notification baseline is kept
  in memory, and the app's saved settings are removed at launch, so no test
  sees the simulator's earlier cache or settings.

Either launch sends every API request, the check of a server being added
included, through that in-app transport, which stops the app unless the request
names a reserved domain and logs it in the `test-launch` category of the app's
subsystem. The revision stream stays idle, and media addresses resolve against
the reserved server. To list what a run asked for, read the simulator's log:

```bash
xcrun simctl spawn booted log show --last 15m --predicate 'subsystem == "com.yexca.kanonavi" AND category == "test-launch"'
```

A UI test that launches the app without `XCUIApplication.kanoNavi` reads the
configured server and the simulator's saved copy, so new UI tests always use
it.

### Widget Extension

The system starts `KanoNaviWidgets` on its own whenever a test run installs
the app. For an install with no placed widget it asks only for the widget's
descriptions and relevances, which read nothing from the network; the widget
gallery's snapshot and placeholder show sample content. The extension reads
`/api/calendar` from its configured server only for a widget placed on the
Home Screen or Lock Screen, and the system reloads every placed widget each
time the app is installed, as well as at the timeline's reload date.

The extension has no test hook. It receives none of the test's environment
and shares no container with the app, so it cannot tell a test run from a
person's Debug install, where a placed widget must read the real server.
Keep the simulators that run tests free of placed Kano Navi widgets and of
other installs of the app, such as a build under another bundle identifier,
whose placed widget keeps reading its own server between runs. To list the
installs and the timelines the system asked for:

```bash
xcrun simctl listapps booted | grep -i kanonavi
```

```bash
xcrun simctl spawn booted log show --last 1h --predicate 'process == "chronod" AND eventMessage CONTAINS "kanonavi" AND eventMessage CONTAINS "getTimelines"'
```

`getTimelines` appears only for a placed widget; remove it, or the stray
install with `xcrun simctl uninstall booted <bundle identifier>`, before a
run.

## Local Integration Verification

To inspect real UI behavior against a running server without modifying
production data, run `Tools/local-backend/local-backend start` and configure
`Config/Local.xcconfig` as described in
[Tools/local-backend/README.md](../../Tools/local-backend/README.md). Clone
simulators (`xcrun simctl clone`) when running automated visual passes so base
simulators stay clean, and delete temporary clones afterwards.

## Related Docs

- [Local setup](local-dev.md)
- [Design and interaction](design.md)
- [Secure development](security.md)
