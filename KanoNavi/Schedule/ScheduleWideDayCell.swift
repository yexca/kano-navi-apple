import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One day of the wide month grid, as in Calendar on a Mac or an iPad: its
/// number at the top (gray on weekends, white on the tint for today, on the
/// primary color when selected, with the month's short name on the 1st),
/// then room for the row's sale bars (see ``ScheduleWideWeekRow``), its
/// entries as lines (see ``ScheduleWideEntryLine``) and "+n" for those past
/// what fits. Days outside the month in view are dimmed.
///
/// At accessibility text sizes the entries fold into dots and "+n". Clicking
/// the day selects it. It compares equal without its actions, so it is
/// redrawn only when what it shows changes.
struct ScheduleWideDayCell: View, Equatable {
    let date: JapanDate
    let isToday: Bool
    let isSelected: Bool
    /// Whether the day belongs to the month in view.
    let isInMonth: Bool
    /// The day's entries, without those its row draws as sale bars.
    let entries: [ScheduleDayEntry]
    /// The lines under the number the row's sale bars take.
    var barLines = 0
    /// The sale bars on this day the row has no lane for, counted in "+n".
    var hiddenBars = 0
    let metrics: ScheduleWideCellMetrics
    let contentLanguage: ContentLanguage
    let select: () -> Void
    /// Pages by months, for VoiceOver.
    let page: (Int) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.displayScale) private var displayScale

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.date == rhs.date && lhs.isToday == rhs.isToday && lhs.isSelected == rhs.isSelected
            && lhs.isInMonth == rhs.isInMonth && lhs.entries == rhs.entries && lhs.barLines == rhs.barLines
            && lhs.hiddenBars == rhs.hiddenBars && lhs.metrics == rhs.metrics
            && lhs.contentLanguage == rhs.contentLanguage
    }

    /// The opacity of a day outside the month in view.
    static let adjacentOpacity = 0.4

    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            Button(action: select) {
                Color.clear
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(
                itemCount == 0 ? Text(verbatim: "") : Text(.Schedule.dayEntryCount(itemCount))
            )
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityAction(named: Text(.Schedule.previousMonth)) { page(-1) }
            .accessibilityAction(named: Text(.Schedule.nextMonth)) { page(1) }
            VStack(alignment: .leading, spacing: ScheduleWideCellMetrics.lineSpacing) {
                ScheduleWideDayNumber(date: date, isToday: isToday, isSelected: isSelected)
                    .allowsHitTesting(false)
                if barLines > 0 {
                    Color.clear
                        .frame(
                            height: CGFloat(barLines)
                                * (metrics.lineHeight + ScheduleWideCellMetrics.lineSpacing)
                        )
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if entries.isEmpty == false || hiddenBars > 0 {
                    if dynamicTypeSize.isAccessibilitySize {
                        ScheduleDayDots(
                            marks: entries.map { ScheduleDayMark($0) }, capacity: 4,
                            availableWidth: metrics.cellSize.width - ScheduleWideCellMetrics.padding * 2
                        )
                        .padding(.leading, 2)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    } else {
                        lines
                    }
                }
            }
            .padding(ScheduleWideCellMetrics.padding)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipped()
        .opacity(isInMonth ? 1 : Self.adjacentOpacity)
        // The dimming follows the month in view as the grid scrolls.
        .animation(reducesMotion ? nil : .easeInOut(duration: 0.2), value: isInMonth)
        .overlay(alignment: .top) {
            ScheduleHairline()
        }
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(.separator)
                .frame(width: 1 / displayScale)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
    }

    /// The entries that fit, then "+n" for the rest, which never truncates.
    @ViewBuilder
    private var lines: some View {
        let shape = ScheduleWideCellMetrics.lines(
            entryCount: entries.count, hiddenBars: hiddenBars, capacity: metrics.lineCapacity - barLines)
        ForEach(entries.prefix(shape.shown)) { item in
            ScheduleWideEntryLine(
                event: item.event,
                row: ScheduleDayRowModel(item, contentLanguage: contentLanguage, locale: locale),
                showsTime: metrics.showsTimes)
        }
        if shape.more > 0 {
            Text(.Schedule.moreEntries(shape.more))
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 4)
                .allowsHitTesting(false)
        }
    }

    /// The entries and the bars counted in "+n", for VoiceOver.
    private var itemCount: Int {
        entries.count + hiddenBars
    }

    private var accessibilityLabel: Text {
        let title = date.accessibilityTitle(locale: locale)
        return isToday ? Text(.Schedule.todayAccessibility(title)) : Text(verbatim: title)
    }
}
