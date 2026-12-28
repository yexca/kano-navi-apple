import XCTest

extension XCUIApplication {
    /// Chooses `mode` in the phone Schedule's View menu.
    @MainActor
    func switchScheduleMode(to mode: String, file: StaticString = #filePath, line: UInt = #line) {
        let menu = buttons["View"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 5), "No View menu", file: file, line: line)
        menu.tap()

        let item = buttons[mode].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), "No mode \(mode)", file: file, line: line)
        item.tap()
    }
}
