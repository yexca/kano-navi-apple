/// How the Works screens arrange their content: the phone's lists, or the
/// shelves and grids of a wide window.
nonisolated enum WorksLayout: Equatable, Sendable {
    /// Lists and a single column, as on iPhone.
    case list
    /// Shelves of covers, grids of cards and side-by-side details, for a
    /// Mac window and a regular-width iPad.
    case shelves

    /// The layout for a window's `ScreenLayout`. At accessibility text sizes
    /// a wide window keeps the lists, where titles have a row's width to wrap.
    static func forScreen(_ screen: ScreenLayout, isAccessibilitySize: Bool) -> WorksLayout {
        screen == .wide && isAccessibilitySize == false ? .shelves : .list
    }
}
