import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One month in List or the grid, edge to edge, as in Calendar: only its own
/// days in Monday-first weeks (see ``ScheduleMonthWeeks``).
///
/// In the grid its short name sits above the column of its first day, its
/// notice comes first when it is not a fresh read, and space follows it
/// before the next month. In List it is just its weeks over a closing
/// hairline. The List month and the grid's months are this one view, so
/// switching modes changes it in place. It takes plain values and compares
/// equal without its actions, so loading one month redraws only that month,
/// and a pinch, which changes only the zoom's values, redraws none.
struct ScheduleMonthView: View, Equatable {
    let month: JapanDate
    let today: JapanDate
    let days: ScheduleMonthDays?
    let notice: ScheduleNotice?
    /// The grid's zoom, or `nil` to draw the month as List does.
    let zoom: ScheduleGridZoom?
    /// Whether its name stands above it, as in the grid.
    let showsLabel: Bool
    let selectedDate: JapanDate?
    let contentLanguage: ContentLanguage
    let action: (JapanDate) -> Void
    let page: ((Int) -> Void)?
    /// Zooms the grid by levels, for VoiceOver; `nil` in List, so it
    /// changes only with the zoom.
    var zoomBy: ((Int) -> Void)? = nil
    let retry: () -> Void
    /// Reports where the month's weeks are in the scroll view, for the
    /// grid's pinch.
    var weeksFrame: ((CGRect) -> Void)? = nil

    @Environment(\.locale) private var locale

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.month == rhs.month && lhs.today == rhs.today && lhs.days === rhs.days
            && lhs.notice == rhs.notice && lhs.zoom === rhs.zoom && lhs.showsLabel == rhs.showsLabel
            && lhs.selectedDate == rhs.selectedDate && lhs.contentLanguage == rhs.contentLanguage
    }

    var body: some View {
        let isList = zoom == nil
        let weeks = month.monthWeekLayout
        // In the grid every mark carries its title, so a pinch past the
        // threshold for titles finds them ready.
        let marks = ScheduleDayMark.marks(
            of: days, weeks: weeks, titlesIn: isList ? nil : contentLanguage, locale: locale)
        VStack(alignment: .leading, spacing: 0) {
            if let notice {
                ScheduleStatusNotice(notice: notice, retry: retry)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .transition(.opacity)
            }
            if showsLabel {
                ScheduleGridMonthLabel(month: month, isCurrentMonth: month.isInSameMonth(as: today))
                    .transition(.opacity)
            }
            ScheduleMonthWeeks(
                weeks: weeks, today: today, selectedDate: selectedDate, marks: marks, zoom: zoom,
                action: action, page: page, zoomBy: zoomBy, weeksFrame: weeksFrame)
        }
        .padding(.bottom, isList ? 0 : 12)
        .overlay(alignment: .bottom) {
            ScheduleHairline()
                .opacity(isList ? 1 : 0)
        }
        // Seven columns cannot grow past this size on an iPhone.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
