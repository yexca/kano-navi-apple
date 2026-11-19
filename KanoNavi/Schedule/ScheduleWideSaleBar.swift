import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// A sale period's bar across the days of one row in the wide month grid,
/// as Calendar draws an event of several days: its title on a tint of its
/// tag color, squared off where it runs on from the row before or into the
/// row after. A done or cancelled sale fades.
///
/// Clicking it opens its details in a popover anchored to it. The pointer
/// highlights it, a tooltip names its title and the days it runs, and its
/// context menu offers its details, links and Copy Link.
struct ScheduleWideSaleBar: View {
    let bar: ScheduleWideBar
    let contentLanguage: ContentLanguage

    @Environment(\.locale) private var locale
    @State private var showsDetail = false
    @State private var isHovered = false

    var body: some View {
        let event = bar.period.event
        let tag = ScheduleTag(event: event)
        let title = event.resolvedTitle(preference: contentLanguage, interfaceLocale: locale).text
        Button {
            showsDetail = true
        } label: {
            Text(verbatim: title)
                .font(.caption.weight(.medium))
                .strikethrough(event.isCancelled)
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(tag.color)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    tag.color.opacity(ScheduleTag.tintOpacity * (isHovered ? 2 : 1)),
                    in: UnevenRoundedRectangle(
                        topLeadingRadius: bar.continuesBefore ? 0 : 4,
                        bottomLeadingRadius: bar.continuesBefore ? 0 : 4,
                        bottomTrailingRadius: bar.continuesAfter ? 0 : 4,
                        topTrailingRadius: bar.continuesAfter ? 0 : 4)
                )
                .opacity(event.isFadedInSchedule ? ScheduleTag.fadedOpacity : 1)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(summary(title: title))
        .contextMenu {
            ScheduleEntryMenu(event: event) {
                showsDetail = true
            }
        }
        .popover(isPresented: $showsDetail) {
            ScheduleEventDetailView(event: event, isPopover: true)
        }
        .accessibilityLabel(summary(title: title))
    }

    /// The title and the days the sale runs, such as "Nov 3 – Nov 24".
    private func summary(title: String) -> Text {
        let range = String(
            localized: .Schedule.saleRange(
                bar.period.start.monthDayTitle(locale: locale), bar.period.end.monthDayTitle(locale: locale)))
        return Text(.Schedule.entrySummary(title, range))
    }
}
