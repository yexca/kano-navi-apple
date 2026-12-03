import XCTest

final class ScheduleModeUITests: XCTestCase {
    // XCTest runs a synchronous setUp on the main thread.
    override func setUpWithError() throws {
        continueAfterFailure = false
        try MainActor.assumeIsolated {
            try XCTSkipIf(
                UIDevice.current.userInterfaceIdiom == .pad,
                "The View menu is the phone layout's; an iPad's Schedule switches Month and List")
        }
    }

    override func tearDownWithError() throws {
        MainActor.assumeIsolated {
            XCUIDevice.shared.appearance = .light
        }
    }

    @MainActor
    func testSwitchesAcrossAllModesInLightAppearance() throws {
        XCUIDevice.shared.appearance = .light

        let app = XCUIApplication.kanoNavi()
        app.launchArguments += [
            "-scheduleMode", "list",
        ]
        app.launch()

        app.selectTab("Schedule")
        XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 5))

        for mode in ["Details", "Stacked", "Compact", "Details", "List"] {
            switchMode(to: mode, in: app)
            XCTAssertTrue(app.buttons["Today"].exists)
        }
    }

    @MainActor
    func testSwitchesModesInDarkAppearanceAtLargestAccessibilitySize() throws {
        XCUIDevice.shared.appearance = .dark

        let app = XCUIApplication.kanoNavi()
        app.launchArguments += [
            "-scheduleMode", "list",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()

        app.selectTab("Schedule")
        XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 5))

        for mode in ["Details", "Stacked", "Compact", "List"] {
            switchMode(to: mode, in: app)
            XCTAssertTrue(app.buttons["Today"].exists)
        }
    }

    @MainActor
    private func switchMode(to mode: String, in app: XCUIApplication) {
        let menu = app.buttons["View"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()

        let item = app.buttons[mode].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        item.tap()
    }
}
