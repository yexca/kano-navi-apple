import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One day of the wide month grid, as in Calendar on a Mac or an iPad: its
/// number at the top (gray on weekends, white on the tint for today, on the
/// primary color when selected, with the month's short name on the 1st),
/// then its entries as lines (see ``ScheduleWideEntryLine``) and "+n" for
/// those past what fits. Days of the months around it are dimmed.
///
/// At accessibility text sizes the entries fold into dots and "+n". Clicking
/// the day selects it. It compares equal without its actions, so it is
/// redrawn only when what it shows changes.
struct ScheduleWideDayCell: View, Equatable {
    let date: JapanDate
    let isToday: Bool
    let isSelected: Bool
    /// Whether the day belongs to the month on the page.
    let isInMonth: Bool
    let entries: [ScheduleDayEntry]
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
            && lhs.isInMonth == rhs.isInMonth && lhs.entries == rhs.entries && lhs.metrics == rhs.metrics
            && lhs.contentLanguage == rhs.contentLanguage
    }

    /// The opacity of a day of the months around the page's month.
    static let adjacentOpacity = 0.4

    var body: some View {
        ZStack(alignment: .topLeading) {
            Button(action: select) {
                Color.clear
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(
                entries.isEmpty ? Text(verbatim: "") : Text(.Schedule.dayEntryCount(entries.count))
            )
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityAction(named: Text(.Schedule.previousMonth)) { page(-1) }
            .accessibilityAction(named: Text(.Schedule.nextMonth)) { page(1) }
            VStack(alignment: .leading, spacing: ScheduleWideCellMetrics.lineSpacing) {
                ScheduleWideDayNumber(date: date, isToday: isToday, isSelected: isSelected)
                    .allowsHitTesting(false)
                if entries.isEmpty == false {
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
        let shape = ScheduleMode.marks(forEntryCount: entries.count, capacity: metrics.lineCapacity)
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

    private var accessibilityLabel: Text {
        let title = date.accessibilityTitle(locale: locale)
        return isToday ? Text(.Schedule.todayAccessibility(title)) : Text(verbatim: title)
    }
}
