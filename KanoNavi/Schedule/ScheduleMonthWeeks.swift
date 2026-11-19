import KanoNaviCore
import SwiftUI

/// A month's Monday-first weeks of ``ScheduleDayCell``s, with blank places
/// before its first day and after its last, in List and the grid. In List,
/// each day also offers VoiceOver actions for the previous and next month,
/// since swiping the month pages it; in the grid, actions that zoom it.
///
/// In the grid it reads what days draw from the zoom, which changes only at
/// thresholds, and leaves the rows' height to ``ScheduleWeekHeight``, so a
/// pinch resizes the weeks without redrawing their days.
struct ScheduleMonthWeeks: View {
    let weeks: [[JapanDate?]]
    let today: JapanDate
    /// The selected day, shown only in List.
    let selectedDate: JapanDate?
    let marks: [JapanDate: [ScheduleDayMark]]
    /// The grid's zoom, or `nil` in List.
    let zoom: ScheduleGridZoom?
    let action: (JapanDate) -> Void
    /// Pages by months, for VoiceOver; `nil` where swiping does not page.
    let page: ((Int) -> Void)?
    /// Zooms the grid by levels, for VoiceOver; `nil` in List.
    let zoomBy: ((Int) -> Void)?
    /// Reports where the weeks are in the scroll view, for the grid's pinch.
    var weeksFrame: ((CGRect) -> Void)? = nil

    @State private var monthWidth: CGFloat = 0

    var body: some View {
        let style = zoom.map { ScheduleCellStyle.grid($0.marks) } ?? .list
        let dotWidth: CGFloat? = style == .grid(.dots) && monthWidth > 0 ? monthWidth / 7 - 6 : nil
        VStack(spacing: 0) {
            ForEach(weeks.enumerated(), id: \.offset) { _, week in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(week.enumerated(), id: \.offset) { _, date in
                        if let date {
                            cell(date, style: style, dotWidth: dotWidth)
                        } else {
                            Color.clear
                                .frame(maxWidth: .infinity, maxHeight: 0)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .modifier(ScheduleWeekHeight(zoom: zoom))
                .id(ScheduleWeekID(firstDay: week.lazy.compactMap(\.self).first ?? today))
            }
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
            monthWidth = width
        }
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .scrollView)
        } action: { frame in
            weeksFrame?(frame)
        }
    }

    @ViewBuilder
    private func cell(_ date: JapanDate, style: ScheduleCellStyle, dotWidth: CGFloat?) -> some View {
        let cell = ScheduleDayCell(
            date: date, isToday: date == today, isSelected: date == selectedDate, marks: marks[date] ?? [],
            style: style, dotWidth: dotWidth, action: { action(date) }, zoom: zoomBy
        )
        .equatable()
        if let page {
            cell
                .accessibilityAction(named: Text(.Schedule.previousMonth)) { page(-1) }
                .accessibilityAction(named: Text(.Schedule.nextMonth)) { page(1) }
        } else {
            cell
        }
    }
}
