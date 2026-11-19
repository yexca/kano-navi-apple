import SwiftUI
import Testing

@testable import KanoNavi

/// A Mac window is always wide; an iPad is wide only at a regular
/// horizontal size class, and an unknown size class is compact.
struct ScreenLayoutTests {
    @Test(arguments: [
        (true, true, ScreenLayout.wide),
        (true, false, .compact),
        (false, false, .wide),
        (false, true, .wide),
    ])
    func layoutFollowsTheWindow(hasSizeClasses: Bool, isRegularWidth: Bool, expected: ScreenLayout) {
        #expect(
            ScreenLayout.forWindow(hasSizeClasses: hasSizeClasses, isRegularWidth: isRegularWidth) == expected
        )
    }

    @MainActor
    @Test func environmentGivesThePlatformsLayout() {
        var environment = EnvironmentValues()
        #if os(iOS)
            #expect(environment.screenLayout == .compact)
            environment.horizontalSizeClass = .regular
            #expect(environment.screenLayout == .wide)
            environment.horizontalSizeClass = .compact
            #expect(environment.screenLayout == .compact)
        #else
            #expect(environment.screenLayout == .wide)
        #endif
    }
}
