import SwiftUI

/// The wide layout's ‹ Today › beside the month's name. Its text stops
/// growing at the first accessibility size, so the name keeps its room.
struct ScheduleMonthSteps: View {
    let go: (ScheduleMonthStep) -> Void

    var body: some View {
        HStack(spacing: 8) {
            Self.buttons(go: go)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .fixedSize()
    }

    /// The three buttons without a layout of their own, as a toolbar group
    /// takes them.
    @ViewBuilder
    static func buttons(go: @escaping (ScheduleMonthStep) -> Void) -> some View {
        Button(.Schedule.previousMonth, systemImage: "chevron.left") {
            go(.previous)
        }
        .help(Text(.Schedule.previousMonth))
        Button(.Schedule.today) {
            go(.today)
        }
        .help(Text(.Schedule.goToToday))
        Button(.Schedule.nextMonth, systemImage: "chevron.right") {
            go(.next)
        }
        .help(Text(.Schedule.nextMonth))
    }
}

#Preview {
    ScheduleMonthSteps { _ in }
}
