import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One week of the wide month grid: its days (see ``ScheduleWideDayCell``)
/// and blank places where a month starts or ends on a row of its own. It
/// draws the grid lines itself and dims days outside the month in view, so
/// the dimming following the scroll never redraws a day.
///
/// It takes plain values and compares equal without its actions, so
/// scrolling, or loading a month, redraws only the weeks whose days change.
struct ScheduleWideWeekRow: View, Equatable {
    let week: ScheduleWideWeek
    /// Each place's entries; empty for a blank.
    let entries: [[ScheduleDayEntry]]
    /// Today, when the row holds it.
    let today: JapanDate?
    /// Whether each place belongs to the month in view.
    let isInMonth: [Bool]
    /// The cells' sizes, with each cell's size set.
    let metrics: ScheduleWideCellMetrics
    let contentLanguage: ContentLanguage
    let page: (Int) -> Void

    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    /// The opacity of a day outside the month in view.
    static let adjacentOpacity = 0.4

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.week == rhs.week && lhs.entries == rhs.entries && lhs.today == rhs.today
            && lhs.isInMonth == rhs.isInMonth
            && lhs.metrics == rhs.metrics && lhs.contentLanguage == rhs.contentLanguage
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { column in
                if let date = week.days[column] {
                    ScheduleWideDayCell(
                        date: date, isToday: date == today,
                        entries: entries[column], metrics: metrics, contentLanguage: contentLanguage,
                        page: page
                    )
                    .equatable()
                    .opacity(isInMonth[column] ? 1 : Self.adjacentOpacity)
                    // The dimming follows the month in view as the grid scrolls.
                    .animation(reducesMotion ? nil : .easeInOut(duration: 0.2), value: isInMonth[column])
                } else {
                    // A place outside the month, as Calendar draws it on an
                    // iPad: empty, keeping the grid lines.
                    Color.clear
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
        .overlay {
            gridLines
        }
    }

    /// A hairline over the row and one at the leading edge of each place.
    private var gridLines: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { _ in
                Rectangle()
                    .fill(.separator)
                    .frame(width: 1 / displayScale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .overlay(alignment: .top) {
            ScheduleHairline()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
