import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The inline Lock Screen widget: one line with the next entry's time and
/// title, or "Live", "In progress" or "Started" and that entry's title.
struct InlineUpcomingView: View {
    let entry: UpcomingEntry

    @Environment(\.locale) private var locale

    var body: some View {
        switch entry.content {
        case .unavailable:
            Text(.widgetUnavailableTitle)
        case .schedule(let schedule):
            if let item = schedule.next(at: entry.date) {
                Text(.widgetInlineEntry(lead(for: item), item.title))
            } else {
                Text(.widgetNothingScheduled)
            }
        }
    }

    private func lead(for item: WidgetItem) -> String {
        let status = item.status(at: entry.date)
        if status != .next {
            return WidgetFormat.string(status.label, locale: locale)
        }
        guard let startsAt = item.startsAt,
            JSTTimeFormat.showsTime(startsAt: startsAt, timePrecision: item.timePrecision)
        else {
            return JSTTimeFormat.day(item.day, locale: locale)
        }
        let time = JSTTimeFormat.time(startsAt, locale: locale)
        guard item.day != entry.today else { return time }
        return WidgetFormat.weekday(item.day, locale: locale) + " " + time
    }
}
