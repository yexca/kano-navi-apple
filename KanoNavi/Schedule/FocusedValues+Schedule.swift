import SwiftUI

extension FocusedValues {
    /// Pages the Schedule tab's months while it is in front, for the View
    /// menu's Go to Today, Previous Month and Next Month commands.
    @Entry var scheduleMonthPaging: ScheduleMonthPaging?
    /// The wide layout's Month or List mode while the Schedule tab is in
    /// front in that layout, for the View menu's Month and List commands.
    @Entry var scheduleWideMode: Binding<ScheduleWideMode>?
}
