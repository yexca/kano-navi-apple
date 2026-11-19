import KanoNaviCore
import SwiftUI

/// The top of a day in the wide month grid: its number, gray on weekends,
/// in a Berry capsule for today, and on a quiet gray capsule
/// when selected. The 1st of a month is named with its month, such as "Dec 1",
/// as in Calendar.
struct ScheduleWideDayNumber: View {
    let date: JapanDate
    let isToday: Bool
    let isSelected: Bool

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .callout) private var circleSize = 24.0

    var body: some View {
        // The 1st falls back to its number alone where "Dec 1" does not fit.
        ViewThatFits(in: .horizontal) {
            if date.day == 1 {
                label(Text(verbatim: date.monthDayTitle(locale: locale)))
            }
            label(Text(date.day, format: .number))
        }
        .accessibilityHidden(true)
    }

    private func label(_ text: Text) -> some View {
        text
            .font(.callout)
            .monospacedDigit()
            .fontWeight(isMarked || date.day == 1 ? .semibold : .regular)
            .foregroundStyle(numberStyle)
            .lineLimit(1)
            .padding(.horizontal, date.day == 1 ? 6 : 0)
            .frame(minWidth: circleSize, minHeight: circleSize)
            .background {
                if isMarked {
                    Capsule()
                        .fill(isToday ? AnyShapeStyle(.berry) : AnyShapeStyle(.quaternary))
                }
            }
    }

    private var isMarked: Bool {
        isToday || isSelected
    }

    private var numberStyle: AnyShapeStyle {
        if isToday {
            // White on light Berry, dark on the lighter dark Berry, so the
            // number keeps its contrast.
            AnyShapeStyle(.background)
        } else if date.isWeekend, isSelected == false {
            AnyShapeStyle(.secondary)
        } else {
            AnyShapeStyle(.primary)
        }
    }
}
