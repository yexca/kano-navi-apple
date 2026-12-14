import Testing

@testable import KanoNavi

/// A wide window shows the Works shelves and grids unless the text is at an
/// accessibility size; a compact one always shows the lists.
struct WorksLayoutTests {
    @Test(arguments: [
        (ScreenLayout.wide, false, WorksLayout.shelves),
        (.wide, true, .list),
        (.compact, false, .list),
        (.compact, true, .list),
    ])
    func layoutFollowsTheWindowAndTextSize(
        screen: ScreenLayout, isAccessibilitySize: Bool, expected: WorksLayout
    ) {
        #expect(WorksLayout.forScreen(screen, isAccessibilitySize: isAccessibilitySize) == expected)
    }
}
