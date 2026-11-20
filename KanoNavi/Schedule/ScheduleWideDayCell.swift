import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One day of the wide month grid, as in Calendar on a Mac or an iPad: its
/// number at the top (gray on weekends, white on Berry for today, with the
/// month's short name on the 1st),
/// then its entries as lines (see ``ScheduleWideEntryLine``), a sale's
/// opening and closing each on its own day, and "+n" for those past what
/// fits. The row (see ``ScheduleWideWeekRow``) draws the grid lines and dims
/// days outside the month in view, so neither redraws the cell.
///
/// Clicking an entry opens its details (see ``ScheduleWideEntryLine``);
/// a day itself is not selected, so only today is marked. Clicking "+n" opens a popover
/// anchored to the day that lists all its entries (see
/// ``ScheduleWideDayPopover``), as Calendar's "more"
/// popover does. At accessibility text sizes the entries fold into dots and
/// "+n", and clicking a day with entries opens that popover; VoiceOver
/// opens it with an action on the day. It compares equal without its
/// actions, so it is redrawn only when what it shows changes.
struct ScheduleWideDayCell: View, Equatable {
    let date: JapanDate
    let isToday: Bool
    let entries: [ScheduleDayEntry]
    let metrics: ScheduleWideCellMetrics
    let contentLanguage: ContentLanguage
    /// Pages by months, for VoiceOver.
    let page: (Int) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Whether the popover listing the whole day is open.
    @State private var showsDay = false

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.date == rhs.date && lhs.isToday == rhs.isToday
            && lhs.entries == rhs.entries && lhs.metrics == rhs.metrics
            && lhs.contentLanguage == rhs.contentLanguage
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // The day's empty space: it opens the day's popover where the
            // entries are dots, and stands for the day to VoiceOver.
            Color.clear
                .contentShape(.rect)
                .onTapGesture(perform: tapDay)
                .accessibilityElement()
                .accessibilityLabel(accessibilityLabel)
                .accessibilityValue(
                    entries.isEmpty ? Text(verbatim: "") : Text(.Schedule.dayEntryCount(entries.count))
                )
                .accessibilityAction(named: Text(.Schedule.previousMonth)) { page(-1) }
                .accessibilityAction(named: Text(.Schedule.nextMonth)) { page(1) }
                .accessibilityActions {
                    if entries.isEmpty == false {
                        Button(.Schedule.showEntries, action: showDay)
                    }
                }
            VStack(alignment: .leading, spacing: ScheduleWideCellMetrics.lineSpacing) {
                ScheduleWideDayNumber(date: date, isToday: isToday)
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
        .popover(isPresented: $showsDay) {
            ScheduleWideDayPopover(
                date: date, isToday: isToday, entries: entries, contentLanguage: contentLanguage)
        }
        .accessibilityElement(children: .contain)
    }

    /// Where the day's entries are dots, which cannot be clicked one by
    /// one, opens the popover listing them.
    private func tapDay() {
        if dynamicTypeSize.isAccessibilitySize, entries.isEmpty == false {
            showsDay = true
        }
    }

    /// Opens the popover listing all of the day.
    private func showDay() {
        showsDay = true
    }

    /// The entries that fit, then "+n" for the rest, which never truncates.
    @ViewBuilder
    private var lines: some View {
        let shape = ScheduleWideCellMetrics.lines(
            entryCount: entries.count, capacity: metrics.lineCapacity)
        ForEach(entries.prefix(shape.shown)) { item in
            ScheduleWideEntryLine(
                event: item.event,
                row: ScheduleDayRowModel(item, contentLanguage: contentLanguage, locale: locale),
                showsTime: metrics.showsTimes)
        }
        if shape.more > 0 {
            Button(action: showDay) {
                Text(.Schedule.moreEntries(shape.more))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 4)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .help(Text(.Schedule.showEntries))
        }
    }

    private var accessibilityLabel: Text {
        let title = date.accessibilityTitle(locale: locale)
        return isToday ? Text(.Schedule.todayAccessibility(title)) : Text(verbatim: title)
    }
}
