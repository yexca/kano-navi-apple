import XCTest

/// The wide Schedule's Month mode on iPad brings each month stepped to into
/// view, though the notice above the grid changes the weeks' height.
final class ScheduleWideMonthUITests: XCTestCase {
    // XCTest runs a synchronous setUp on the main thread.
    override func setUpWithError() throws {
        continueAfterFailure = false
        try MainActor.assumeIsolated {
            try XCTSkipUnless(
                UIDevice.current.userInterfaceIdiom == .pad, "The wide Schedule is an iPad layout")
        }
    }

    @MainActor
    func testPreviousMonthReachesTheMonthBeforeAtLargestAccessibilitySize() throws {
        let app = XCUIApplication.kanoNavi(language: "ja", locale: "ja_JP")
        app.launchArguments += [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()
        app.selectTab("スケジュール")

        // The bar's title names the month filling most of the weeks in view.
        let bar = app.navigationBars.firstMatch
        for monthsBack in 0...3 {
            if monthsBack > 0 {
                app.buttons["前の月"].firstMatch.tap()
            }
            let expected = try title(monthsBack: monthsBack)
            XCTAssertTrue(
                bar.wait(for: \.identifier, toEqual: expected, timeout: 8),
                "\(monthsBack) months back shows \(bar.identifier) instead of \(expected)")
            // A grid that lands elsewhere names that month a moment later.
            let leaves = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "identifier != %@", expected), object: bar)
            XCTAssertEqual(
                XCTWaiter.wait(for: [leaves], timeout: 1.5), .timedOut,
                "\(expected) turned into \(bar.identifier)")
        }
    }

    /// The Japanese title of the month `monthsBack` months before today's in
    /// Japan.
    private func title(monthsBack: Int) throws -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
        let today = try XCTUnwrap(calendar.dateInterval(of: .month, for: .now)).start
        let month = try XCTUnwrap(calendar.date(byAdding: .month, value: -monthsBack, to: today))
        let parts = calendar.dateComponents([.year, .month], from: month)
        return "\(try XCTUnwrap(parts.year))年\(try XCTUnwrap(parts.month))月"
    }
}
