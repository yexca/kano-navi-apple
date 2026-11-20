import KanoNaviCore
import SwiftUI

/// Scrolls the wide month grid when the model's month changes from outside
/// it, as a link or the List mode does. It reads the month itself, so the
/// month the grid names as it scrolls does not redraw the grid.
struct ScheduleWideMonthFollower: ViewModifier {
    let model: ScheduleModel
    /// The month the grid last named from the weeks in view.
    @Binding var browsedMonth: JapanDate?
    let scroll: (JapanDate) -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: model.displayedMonth) { _, month in
                guard month != browsedMonth else { return }
                browsedMonth = month
                scroll(model.selectedDate.isInSameMonth(as: month) ? model.selectedDate : month)
            }
    }
}
