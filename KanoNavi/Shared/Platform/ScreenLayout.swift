import SwiftUI

/// How much room a screen has: the phone layout, or the wide one of a Mac
/// window and a regular-width iPad.
nonisolated enum ScreenLayout: Equatable, Sendable {
    /// iPhone, and iPad in a compact-width window such as Split View.
    case compact
    /// A Mac window, and iPad in a regular-width window.
    case wide

    /// The layout of a window: wide on a platform without size classes (the
    /// Mac), else wide only at a regular horizontal size class. An unknown
    /// size class counts as compact.
    static func forWindow(hasSizeClasses: Bool, isRegularWidth: Bool) -> ScreenLayout {
        guard hasSizeClasses else { return .wide }
        return isRegularWidth ? .wide : .compact
    }
}

extension EnvironmentValues {
    /// The layout for the window's current width. It follows an iPad's
    /// horizontal size class as the window resizes.
    var screenLayout: ScreenLayout {
        #if os(iOS)
            ScreenLayout.forWindow(hasSizeClasses: true, isRegularWidth: horizontalSizeClass == .regular)
        #else
            ScreenLayout.forWindow(hasSizeClasses: false, isRegularWidth: true)
        #endif
    }
}
