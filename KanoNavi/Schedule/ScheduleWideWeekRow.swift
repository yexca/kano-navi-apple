import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One week of the wide month grid: its days (see ``ScheduleWideDayCell``),
/// blank places where a month starts or ends on a row of its own, and the
/// sale periods running across its days as bars (see
/// ``ScheduleWideSaleBar``) in lanes under the day numbers. Bars past the
/// lanes that leave a line for "+n" are counted in their days' "+n". It
/// draws the grid lines itself and dims days outside the month in view, so
/// the dimming following the scroll never redraws a day.
///
/// It takes plain values and compares equal without its actions, so
/// scrolling, or loading a month, redraws only the weeks whose days change.
struct ScheduleWideWeekRow: View, Equatable {
    let week: ScheduleWideWeek
    /// Each place's entries, without those drawn as bars; empty for a blank.
    let entries: [[ScheduleDayEntry]]
    /// Each place's entries, those drawn as bars included, for its popover.
    let dayEntries: [[ScheduleDayEntry]]
    let bars: [ScheduleWideBar]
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
        lhs.week == rhs.week && lhs.entries == rhs.entries && lhs.dayEntries == rhs.dayEntries
            && lhs.bars == rhs.bars && lhs.today == rhs.today
            && lhs.isInMonth == rhs.isInMonth
            && lhs.metrics == rhs.metrics && lhs.contentLanguage == rhs.contentLanguage
    }

    var body: some View {
        let lanes = Self.shownLanes(of: bars, lineCapacity: metrics.lineCapacity)
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { column in
                if let date = week.days[column] {
                    ScheduleWideDayCell(
                        date: date, isToday: date == today,
                        entries: entries[column], dayEntries: dayEntries[column],
                        runningSales: bars.filter { bar in
                            bar.columns.contains(column) && bar.period.start != date && bar.period.end != date
                        }.map(\.period),
                        barLines: lanes,
                        hiddenBars: bars.filter { $0.lane >= lanes && $0.columns.contains(column) }.count,
                        metrics: metrics, contentLanguage: contentLanguage,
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
        .overlay(alignment: .topLeading) {
            // Each bar places itself from the row's top-leading corner.
            ZStack(alignment: .topLeading) {
                ForEach(bars.filter { $0.lane < lanes }) { bar in
                    barView(bar)
                }
            }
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

    private func barView(_ bar: ScheduleWideBar) -> some View {
        let width = metrics.cellSize.width
        let inset: CGFloat = 3
        let leading = CGFloat(bar.columns.lowerBound) * width + (bar.continuesBefore ? 0 : inset)
        let trailing = CGFloat(bar.columns.upperBound + 1) * width - (bar.continuesAfter ? 0 : inset)
        let top =
            ScheduleWideCellMetrics.padding + metrics.headerHeight + ScheduleWideCellMetrics.lineSpacing
            + CGFloat(bar.lane) * (metrics.lineHeight + ScheduleWideCellMetrics.lineSpacing)
        return ScheduleWideSaleBar(bar: bar, contentLanguage: contentLanguage)
            .frame(width: max(trailing - leading, 0), height: metrics.lineHeight)
            .offset(x: leading, y: top)
    }

    /// The lanes the row draws: as many as its bars need, leaving at least
    /// one line under them for entries or "+n".
    nonisolated static func shownLanes(of bars: [ScheduleWideBar], lineCapacity: Int) -> Int {
        let needed = (bars.map(\.lane).max() ?? -1) + 1
        return min(needed, max(lineCapacity - 1, 0))
    }
}
