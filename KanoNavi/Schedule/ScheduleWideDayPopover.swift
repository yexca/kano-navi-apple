import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// All of a day of the wide month grid, in a popover anchored to the day,
/// as Calendar's "more" popover: the day's date (in Berry for today), a
/// quiet caption saying the times are in JST, the day's entries as the List
/// mode draws them, and the sales running through it with the days they
/// run. Clicking one shows its details in the same popover, with a way back
/// to the day.
struct ScheduleWideDayPopover: View {
    let date: JapanDate
    let isToday: Bool
    let entries: [ScheduleDayEntry]
    /// The sales running through the day without opening or closing on it.
    let sales: [ScheduleSalePeriod]
    let contentLanguage: ContentLanguage

    @Environment(\.locale) private var locale
    /// The entry whose details are shown, or `nil` for the day.
    @State private var opened: ScheduleEvent?

    var body: some View {
        ZStack {
            if let opened {
                VStack(alignment: .leading, spacing: 0) {
                    Button(action: close) {
                        Label {
                            Text(verbatim: date.dayTitle(locale: locale))
                        } icon: {
                            Image(systemName: "chevron.left")
                        }
                    }
                    .buttonStyle(.borderless)
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                    ScheduleEventDetailView(event: opened, isPopover: true)
                }
                .transition(.opacity)
            } else {
                day
                    .transition(.opacity)
            }
        }
        .animation(ScheduleModeSwitch.crossFadeAnimation, value: opened?.id)
    }

    private var day: some View {
        let rows = entries.map { ScheduleDayRowModel($0, contentLanguage: contentLanguage, locale: locale) }
        return List {
            Section {
                ForEach(Array(zip(entries, rows)), id: \.0.id) { item, row in
                    Button {
                        opened = item.event
                    } label: {
                        ScheduleDayEntryRow(row: row)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .help(ScheduleWideEntryLine.summary(of: row))
                }
                ForEach(sales) { sale in
                    Button {
                        opened = sale.event
                    } label: {
                        ScheduleWideSaleRow(period: sale, contentLanguage: contentLanguage)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: date.dayTitle(locale: locale))
                        .font(.headline)
                        .foregroundStyle(isToday ? Color.berry : Color.primary)
                        .accessibilityLabel(
                            isToday
                                ? Text(.Schedule.todayAccessibility(date.accessibilityTitle(locale: locale)))
                                : Text(verbatim: date.accessibilityTitle(locale: locale))
                        )
                        .accessibilityAddTraits(.isHeader)
                    if rows.contains(where: \.isTimed) {
                        Text(.Schedule.timesInJST)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .textCase(nil)
            }
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .frame(minWidth: 300, idealWidth: 360, maxWidth: 440, minHeight: 360, idealHeight: 460)
    }

    private func close() {
        opened = nil
    }
}
