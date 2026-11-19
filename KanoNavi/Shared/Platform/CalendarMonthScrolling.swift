/// How a wide month grid scrolls on each platform, after its Calendar app.
///
/// On a Mac, weeks run on across months with the days outside the month in
/// view dimmed, and scrolling settles on a whole week. On an iPad, each month
/// starts on a row of its own with blank places around it, and scrolling
/// stops wherever it is let go.
nonisolated struct CalendarMonthScrolling: Equatable, Sendable {
    /// Whether weeks run on across months instead of each month starting
    /// on a row of its own.
    let runsWeeksAcrossMonths: Bool
    /// Whether scrolling settles with a whole week at the top.
    let snapsToWeeks: Bool

    /// The current platform's scrolling.
    static var platform: CalendarMonthScrolling {
        #if os(macOS)
            CalendarMonthScrolling(runsWeeksAcrossMonths: true, snapsToWeeks: true)
        #else
            CalendarMonthScrolling(runsWeeksAcrossMonths: false, snapsToWeeks: false)
        #endif
    }
}
