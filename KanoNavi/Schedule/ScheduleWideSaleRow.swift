import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// A sale running through a day, in that day's popover: its title on a tint
/// of its tag color, as its bar draws it, and the days it runs.
struct ScheduleWideSaleRow: View {
    let period: ScheduleSalePeriod
    let contentLanguage: ContentLanguage

    @Environment(\.locale) private var locale

    var body: some View {
        let event = period.event
        let tag = ScheduleTag(event: event)
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: event.resolvedTitle(preference: contentLanguage, interfaceLocale: locale).text)
                .font(.body.weight(.medium))
                .strikethrough(event.isCancelled)
                .foregroundStyle(tag.color)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(tag.color.opacity(ScheduleTag.tintOpacity), in: .rect(cornerRadius: 4))
            Text(
                .Schedule.saleRange(
                    period.start.monthDayTitle(locale: locale), period.end.monthDayTitle(locale: locale))
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .opacity(event.isFadedInSchedule ? ScheduleTag.fadedOpacity : 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}
