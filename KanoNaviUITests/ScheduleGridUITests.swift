import XCTest

/// Today in the phone layout's grid, after someone has scrolled the grid by
/// hand, which only a UI test can do.
final class ScheduleGridUITests: XCTestCase {
    // XCTest runs a synchronous setUp on the main thread.
    override func setUpWithError() throws {
        continueAfterFailure = false
        try MainActor.assumeIsolated {
            try XCTSkipIf(
                UIDevice.current.userInterfaceIdiom == .pad,
                "The grid is the phone layout's; an iPad's Schedule shows the wide month")
        }
    }

    @MainActor
    func testTodayComesBackAfterAZoomInAnotherMonth() {
        let app = launchCompactGrid()
        let firstDay = firstDayOfThisMonth(in: app)
        let top = firstDay.frame.minY
        scrollToEarlierMonths(in: app, awayFrom: firstDay, top: top)

        app.switchScheduleMode(to: "Details")
        app.buttons["Today"].tap()

        XCTAssertTrue(stays(firstDay, at: top), "Today did not bring its month to the top")
    }

    @MainActor
    private func launchCompactGrid() -> XCUIApplication {
        let app = XCUIApplication.kanoNavi()
        app.launchArguments += ["-scheduleMode", "compact"]
        app.launch()
        app.selectTab("Schedule")
        return app
    }

    /// The first day of today's month in Japan, once the grid has opened on
    /// it. VoiceOver reads "Today" before the date of today.
    @MainActor
    private func firstDayOfThisMonth(in app: XCUIApplication) -> XCUIElement {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo") ?? .gmt
        let start = calendar.dateInterval(of: .month, for: .now)?.start ?? .now
        var style = Date.FormatStyle(date: .complete, time: .omitted)
        style.locale = Locale(identifier: "en_US")
        style.timeZone = calendar.timeZone
        let day = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", start.formatted(style)))
            .firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 10), "The grid did not open on this month")
        // The grid settles for about a second after it opens.
        RunLoop.current.run(until: .now + 1.5)
        return day
    }

    @MainActor
    private func scrollToEarlierMonths(in app: XCUIApplication, awayFrom day: XCUIElement, top: CGFloat) {
        app.swipeDown(velocity: .fast)
        XCTAssertFalse(isAtTop(day, top), "The grid did not scroll")
    }

    /// Whether `day` comes to `top` within 5 seconds and is still there a
    /// second and a half later.
    @MainActor
    private func stays(_ day: XCUIElement, at top: CGFloat) -> Bool {
        let deadline = Date.now + 5
        while isAtTop(day, top) == false {
            guard Date.now < deadline else { return false }
            RunLoop.current.run(until: .now + 0.2)
        }
        RunLoop.current.run(until: .now + 1.5)
        return isAtTop(day, top)
    }

    @MainActor
    private func isAtTop(_ day: XCUIElement, _ top: CGFloat) -> Bool {
        day.exists && abs(day.frame.minY - top) < 2
    }
}
