import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One day of the wide month grid, as in Calendar on a Mac or an iPad: its
/// number at the top (gray on weekends, white on Berry for today, with the
/// month's short name on the 1st),
/// then room for the row's sale bars (see ``ScheduleWideWeekRow``), its
/// entries as lines (see ``ScheduleWideEntryLine``) and "+n" for those past
/// what fits. The row draws the grid lines and dims days outside the month
/// in view, so neither redraws the cell.
///
/// Clicking an entry opens its details (see ``ScheduleWideEntryLine``);
/// a day itself is not selected, so only today is marked. Clicking "+n" opens a popover
/// anchored to the day that lists all its entries and the sales running
/// through it (see ``ScheduleWideDayPopover``), as Calendar's "more"
/// popover does. At accessibility text sizes the entries fold into dots and
/// "+n", and clicking a day with entries opens that popover; VoiceOver
/// opens it with an action on the day. It compares equal without its
/// actions, so it is redrawn only when what it shows changes.
struct ScheduleWideDayCell: View, Equatable {
    let date: JapanDate
    let isToday: Bool
    /// The day's entries, without those its row draws as sale bars.
    let entries: [ScheduleDayEntry]
    /// The day's entries, those drawn as sale bars included, for its popover.
    let dayEntries: [ScheduleDayEntry]
    /// The sales running through the day without opening or closing on it.
    let runningSales: [ScheduleSalePeriod]
    /// The lines under the number the row's sale bars take.
    var barLines = 0
    /// The sale bars on this day the row has no lane for, counted in "+n".
    var hiddenBars = 0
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
            && lhs.entries == rhs.entries && lhs.dayEntries == rhs.dayEntries
            && lhs.runningSales == rhs.runningSales && lhs.barLines == rhs.barLines
            && lhs.hiddenBars == rhs.hiddenBars && lhs.metrics == rhs.metrics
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
                    itemCount == 0 ? Text(verbatim: "") : Text(.Schedule.dayEntryCount(itemCount))
                )
                .accessibilityAction(named: Text(.Schedule.previousMonth)) { page(-1) }
                .accessibilityAction(named: Text(.Schedule.nextMonth)) { page(1) }
                .accessibilityActions {
                    if hasItems {
                        Button(.Schedule.showEntries, action: showDay)
                    }
                }
            VStack(alignment: .leading, spacing: ScheduleWideCellMetrics.lineSpacing) {
                ScheduleWideDayNumber(date: date, isToday: isToday)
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
        .popover(isPresented: $showsDay) {
            ScheduleWideDayPopover(
                date: date, isToday: isToday, entries: dayEntries, sales: runningSales,
                contentLanguage: contentLanguage)
        }
        .accessibilityElement(children: .contain)
    }

    /// Whether the day has anything its popover lists.
    private var hasItems: Bool {
        dayEntries.isEmpty == false || runningSales.isEmpty == false
    }

    /// Where the day's entries are dots, which cannot be clicked one by
    /// one, opens the popover listing them.
    private func tapDay() {
        if dynamicTypeSize.isAccessibilitySize, hasItems {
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
            entryCount: entries.count, hiddenBars: hiddenBars, capacity: metrics.lineCapacity - barLines)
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

    /// The entries and the bars counted in "+n", for VoiceOver.
    private var itemCount: Int {
        entries.count + hiddenBars
    }

    private var accessibilityLabel: Text {
        let title = date.accessibilityTitle(locale: locale)
        return isToday ? Text(.Schedule.todayAccessibility(title)) : Text(verbatim: title)
    }
}
