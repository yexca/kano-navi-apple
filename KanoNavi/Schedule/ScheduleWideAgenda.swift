import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The month's entries day by day in the wide layout's List mode, each day
/// under a header naming its date (in Berry for today), under a quiet
/// caption saying the times are in JST. Selecting a day scrolls to it, or
/// to the next day with entries; a month without entries shows one line.
struct ScheduleWideAgenda: View {
    let month: JapanDate
    let days: ScheduleMonthDays?
    let selectedDate: JapanDate
    let today: JapanDate
    let isLoading: Bool
    let contentLanguage: ContentLanguage
    let refresh: () async -> Void

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        let dates = days?.datesWithEntries ?? []
        ScrollViewReader { proxy in
            List {
                ForEach(dates, id: \.self) { date in
                    // The date heads its entries as a row of its own, so it
                    // scrolls with them instead of pinning over them.
                    header(date)
                        .padding(.top, date == dates.first ? 0 : 12)
                        .id(date)
                    ForEach(days?.entries(on: date) ?? []) { item in
                        ScheduleWideAgendaRow(
                            event: item.event,
                            row: ScheduleDayRowModel(item, contentLanguage: contentLanguage, locale: locale))
                    }
                }
                .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .overlay {
                if dates.isEmpty {
                    emptyState
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if dates.isEmpty == false {
                    Text(.Schedule.timesInJST)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal)
                        .padding(.vertical, 4)
                        .background(.background)
                }
            }
            .refreshableScreen {
                await refresh()
            }
            .onAppear {
                scroll(to: selectedDate, in: dates, with: proxy, animated: false)
            }
            .onChange(of: selectedDate) { _, date in
                scroll(to: date, in: dates, with: proxy, animated: true)
            }
            .onChange(of: dates) {
                scroll(to: selectedDate, in: dates, with: proxy, animated: false)
            }
        }
    }

    private func header(_ date: JapanDate) -> some View {
        let title = date.dayTitle(locale: locale)
        return Text(verbatim: title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(date == today ? AnyShapeStyle(.berry) : AnyShapeStyle(.primary))
            .accessibilityLabel(
                date == today
                    ? Text(.Schedule.todayAccessibility(date.accessibilityTitle(locale: locale)))
                    : Text(verbatim: date.accessibilityTitle(locale: locale))
            )
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var emptyState: some View {
        if isLoading, days == nil {
            ProgressView(.Schedule.loading)
        } else if days != nil {
            Text(.Schedule.noEntries)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding()
        }
    }

    /// Brings the selected day to the top, or the next day with entries, or
    /// the last when none follows.
    private func scroll(
        to date: JapanDate, in dates: [JapanDate], with proxy: ScrollViewProxy, animated: Bool
    ) {
        guard let target = ScheduleWideAgenda.scrollTarget(for: date, in: dates) else { return }
        withAnimation(animated && reducesMotion == false ? .smooth : nil) {
            proxy.scrollTo(target, anchor: .top)
        }
    }

    /// The day shown first for a selected date: it, or the next day with
    /// entries, or the last day with entries when none follows.
    nonisolated static func scrollTarget(for date: JapanDate, in dates: [JapanDate]) -> JapanDate? {
        dates.first { $0 >= date } ?? dates.last
    }
}
