import SwiftUI

extension ToolbarItemPlacement {
    /// The leading end of the navigation bar on iOS; on macOS the window
    /// toolbar's leading end, beside the title.
    static var barLeading: ToolbarItemPlacement {
        #if os(iOS)
            .topBarLeading
        #else
            .navigation
        #endif
    }

    /// Where a screen's view switcher goes: the middle of the window toolbar
    /// on macOS, as in Calendar; the leading end of the navigation bar on
    /// iOS, since an iPad's tab bar takes the middle.
    static var barViewSwitcher: ToolbarItemPlacement {
        #if os(iOS)
            .topBarLeading
        #else
            .principal
        #endif
    }

    /// The trailing end of the navigation bar on iOS; on macOS the window
    /// toolbar's trailing end.
    static var barTrailing: ToolbarItemPlacement {
        #if os(iOS)
            .topBarTrailing
        #else
            .primaryAction
        #endif
    }
}
