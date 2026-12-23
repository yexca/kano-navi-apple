import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The heading over one day's entries in Coming Up: Today, Tomorrow, or the
/// weekday and date.
struct NowComingUpDayHeader: View {
    let date: JapanDate
    let today: JapanDate

    @Environment(\.locale) private var locale

    var body: some View {
        Group {
            if date == today {
                Text(.Now.comingUpToday)
            } else if date == today.addingDays(1) {
                Text(.Now.comingUpTomorrow)
            } else {
                Text(verbatim: JSTTimeFormat.day(date, locale: locale))
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)
        .accessibilityAddTraits(.isHeader)
    }
}
