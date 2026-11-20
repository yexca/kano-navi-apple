import KanoNaviCore
import SwiftUI

/// Scrolls the phone layout's grid to the model's month when it changes
/// from outside the grid, as Today does. It reads the month itself, so the
/// month the grid names as it scrolls does not redraw the grid.
struct ScheduleGridMonthFollower: ViewModifier {
    let model: ScheduleModel
    /// The month scrolling last brought to the top.
    let scrolledMonth: JapanDate?
    let scroll: (JapanDate) -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: model.displayedMonth) { _, month in
                if month != scrolledMonth {
                    scroll(month)
                }
            }
    }
}
