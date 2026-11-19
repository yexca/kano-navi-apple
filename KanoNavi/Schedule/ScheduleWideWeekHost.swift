import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One week of the wide month grid as the model shows it: dimmed outside the
/// month in view where weeks run on across months, with today marked. It
/// reads the month in view from the model itself, so a change of month
/// redraws the weeks on screen rather than the grid, and only weeks whose
/// days change redraw their cells.
struct ScheduleWideWeekHost: View {
    let model: ScheduleModel
    let week: ScheduleWideWeek
    let entries: [[ScheduleDayEntry]]
    /// Each place's entries, those drawn as bars included, for its popover.
    let dayEntries: [[ScheduleDayEntry]]
    let bars: [ScheduleWideBar]
    let runsWeeksAcrossMonths: Bool
    let metrics: ScheduleWideCellMetrics
    let contentLanguage: ContentLanguage
    let page: (Int) -> Void

    var body: some View {
        let today = model.today
        ScheduleWideWeekRow(
            week: week, entries: entries, dayEntries: dayEntries, bars: bars,
            today: week.contains(today) ? today : nil,
            isInMonth: isInMonth, metrics: metrics, contentLanguage: contentLanguage, page: page
        )
        .equatable()
    }

    /// Whether each place belongs to the month in view; every place does
    /// where each month has rows of its own, and the month is then not read.
    private var isInMonth: [Bool] {
        guard runsWeeksAcrossMonths else { return Array(repeating: true, count: week.days.count) }
        let month = model.displayedMonth
        return week.days.map { $0?.isInSameMonth(as: month) ?? true }
    }
}
