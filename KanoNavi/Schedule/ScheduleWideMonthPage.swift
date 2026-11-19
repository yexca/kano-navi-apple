import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One month of the wide layout filling its page, as in Calendar on a Mac or
/// an iPad: Monday-first weeks splitting the page's height evenly, with the
/// days of the months around it dimmed (see ``ScheduleWideDayCell``). It
/// takes plain values and compares equal without its actions, so loading
/// one month redraws only the pages that show its days.
struct ScheduleWideMonthPage: View, Equatable {
    let month: JapanDate
    let today: JapanDate
    let selectedDate: JapanDate
    /// The entries of the month before, this month and the month after.
    let previousDays: ScheduleMonthDays?
    let days: ScheduleMonthDays?
    let nextDays: ScheduleMonthDays?
    /// The cells' measured sizes; the page sets each cell's size.
    let metrics: ScheduleWideCellMetrics
    let pageSize: CGSize
    let contentLanguage: ContentLanguage
    let select: (JapanDate) -> Void
    let page: (Int) -> Void

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.month == rhs.month && lhs.today == rhs.today && lhs.selectedDate == rhs.selectedDate
            && lhs.previousDays === rhs.previousDays && lhs.days === rhs.days
            && lhs.nextDays === rhs.nextDays && lhs.metrics == rhs.metrics && lhs.pageSize == rhs.pageSize
            && lhs.contentLanguage == rhs.contentLanguage
    }

    var body: some View {
        let weeks = month.monthGridDays()
        var cellMetrics = metrics
        cellMetrics.cellSize = CGSize(
            width: pageSize.width / 7, height: pageSize.height / CGFloat(max(weeks.count, 1)))
        return VStack(spacing: 0) {
            ForEach(weeks.enumerated(), id: \.offset) { _, week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self) { date in
                        ScheduleWideDayCell(
                            date: date, isToday: date == today, isSelected: date == selectedDate,
                            isInMonth: date.isInSameMonth(as: month), entries: entries(on: date),
                            metrics: cellMetrics, contentLanguage: contentLanguage,
                            select: { select(date) }, page: page
                        )
                        .equatable()
                    }
                }
                .frame(height: cellMetrics.cellSize.height > 0 ? cellMetrics.cellSize.height : nil)
                .frame(maxHeight: .infinity)
            }
        }
    }

    private func entries(on date: JapanDate) -> [ScheduleDayEntry] {
        if date.isInSameMonth(as: month) {
            days?.entries(on: date) ?? []
        } else if date < month {
            previousDays?.entries(on: date) ?? []
        } else {
            nextDays?.entries(on: date) ?? []
        }
    }
}
