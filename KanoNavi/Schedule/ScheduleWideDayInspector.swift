import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The selected day's entries in the wide layout's inspector beside the
/// Month mode, as in Calendar: the day's date (in Berry for today), a quiet
/// caption saying the times are in JST, and the day's entries as the List
/// mode draws them, or one line when it has none.
struct ScheduleWideDayInspector: View {
    let date: JapanDate
    let today: JapanDate
    let entries: [ScheduleDayEntry]
    /// Whether the day's month has loaded, so an empty day says so.
    let isLoaded: Bool
    let contentLanguage: ContentLanguage

    @Environment(\.locale) private var locale

    var body: some View {
        let rows = entries.map { ScheduleDayRowModel($0, contentLanguage: contentLanguage, locale: locale) }
        List {
            Section {
                ForEach(Array(zip(entries, rows)), id: \.0.id) { item, row in
                    ScheduleWideAgendaRow(event: item.event, row: row)
                }
                .listRowSeparator(.hidden)
            } header: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: date.dayTitle(locale: locale))
                        .font(.headline)
                        .foregroundStyle(date == today ? Color.berry : Color.primary)
                        .accessibilityLabel(
                            date == today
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
        }
        .listStyle(.plain)
        .overlay {
            if entries.isEmpty {
                if isLoaded {
                    Text(.Schedule.noEntries)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                } else {
                    ProgressView(.Schedule.loading)
                }
            }
        }
    }
}
