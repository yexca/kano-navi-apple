import SwiftUI

/// The View menu's Schedule commands, which act only while the Schedule tab
/// is in front: Month (⌘1) and List (⌘2) in the wide layout, then Go to
/// Today (⌘T), Previous Month (⌘←) and Next Month (⌘→). An iPad with a
/// hardware keyboard lists them too.
struct ScheduleCommands: Commands {
    @FocusedValue(\.scheduleMonthPaging) private var paging
    @FocusedValue(\.scheduleWideMode) private var wideMode

    var body: some Commands {
        CommandGroup(before: .toolbar) {
            ForEach(ScheduleWideMode.allCases) { mode in
                Toggle(isOn: isShowing(mode)) {
                    Label(mode.title, systemImage: mode.systemImage)
                }
                .keyboardShortcut(mode.commandKey)
                .disabled(wideMode == nil)
            }
            Divider()
            Button(.Schedule.goToToday, systemImage: "calendar.badge.clock") {
                paging?(.today)
            }
            .keyboardShortcut("t")
            .disabled(paging == nil)
            Button(.Schedule.previousMonth, systemImage: "chevron.left") {
                paging?(.previous)
            }
            .keyboardShortcut(.leftArrow)
            .disabled(paging == nil)
            Button(.Schedule.nextMonth, systemImage: "chevron.right") {
                paging?(.next)
            }
            .keyboardShortcut(.rightArrow)
            .disabled(paging == nil)
            Divider()
        }
    }

    /// Checked for the mode on screen; choosing it shows that mode.
    private func isShowing(_ mode: ScheduleWideMode) -> Binding<Bool> {
        Binding {
            wideMode?.wrappedValue == mode
        } set: { isOn in
            if isOn {
                wideMode?.wrappedValue = mode
            }
        }
    }
}

extension ScheduleWideMode {
    /// The command's key with ⌘, in the toolbar control's order.
    fileprivate var commandKey: KeyEquivalent {
        switch self {
        case .month: "1"
        case .list: "2"
        }
    }
}
