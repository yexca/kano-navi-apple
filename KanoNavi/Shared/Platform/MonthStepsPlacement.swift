/// Where a wide calendar puts ‹ Today ›.
///
/// A Mac window's toolbar has room for it. An iPad's bar shares its width
/// with the tab bar and folds the buttons into an overflow menu where that
/// leaves too little, as on an iPad mini or an 11-inch iPad in portrait, so
/// there they stand beside the month's name.
nonisolated enum MonthStepsPlacement: Equatable, Sendable {
    case toolbar
    case heading

    /// The current platform's place.
    static var platform: MonthStepsPlacement {
        #if os(macOS)
            .toolbar
        #else
            .heading
        #endif
    }
}
