import XCTest

/// The wide Schedule's ‹ Today › stands beside the month's name on iPad,
/// where it stays in reach however little room the tab bar leaves.
final class ScheduleWideUITests: XCTestCase {
    // XCTest runs a synchronous setUp on the main thread.
    override func setUpWithError() throws {
        continueAfterFailure = false
        try MainActor.assumeIsolated {
            try XCTSkipUnless(
                UIDevice.current.userInterfaceIdiom == .pad, "The wide Schedule is an iPad layout")
        }
    }

    @MainActor
    func testMonthStepsMoveFromMonthToMonth() throws {
        let app = XCUIApplication.kanoNavi()
        // List pages whole months, so the bar's title names the month stepped
        // to; Month names the one filling most of the weeks in view.
        app.launchArguments += ["-scheduleWideMode", "list"]
        app.launch()
        app.selectTab("Schedule")
        assertInReach(["Previous Month", "Today", "Next Month"], in: app)

        let bar = app.navigationBars.firstMatch
        let month = bar.identifier
        XCTAssertFalse(month.isEmpty)
        app.buttons["Previous Month"].tap()
        XCTAssertTrue(leaves(month, bar), "Previous Month kept the month")
        app.buttons["Next Month"].tap()
        XCTAssertTrue(bar.wait(for: \.identifier, toEqual: month, timeout: 5), "Next Month missed the month")
        app.buttons["Next Month"].tap()
        XCTAssertTrue(leaves(month, bar), "Next Month kept the month")
        app.buttons["Today"].tap()
        XCTAssertTrue(bar.wait(for: \.identifier, toEqual: month, timeout: 5), "Today missed the month")
        attachScreenshot(named: "schedule-wide-list-en")
    }

    @MainActor
    func testMonthStepsStayInReachAtLargestAccessibilitySize() throws {
        let app = XCUIApplication.kanoNavi(language: "ja", locale: "ja_JP")
        app.launchArguments += [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()
        app.selectTab("スケジュール")
        assertInReach(["前の月", "今日", "次の月"], in: app)
        attachScreenshot(named: "schedule-wide-month-ja-ax5")
    }

    @MainActor
    private func assertInReach(_ labels: [String], in app: XCUIApplication) {
        for label in labels {
            let button = app.buttons[label]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "No \(label)")
            XCTAssertTrue(button.isHittable, "\(label) is out of reach")
        }
    }

    /// Whether `bar` names another month than `month` within 5 seconds.
    @MainActor
    private func leaves(_ month: String, _ bar: XCUIElement) -> Bool {
        let change = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "identifier != %@", month), object: bar)
        return XCTWaiter.wait(for: [change], timeout: 5) == .completed
    }

    @MainActor
    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
