import SwiftUI

/// The grid's pinned month name. It reads the model's month itself, so
/// scrolling into another month redraws only the name.
struct ScheduleGridHeading: View {
    let model: ScheduleModel

    var body: some View {
        ScheduleMonthHeader(month: model.displayedMonth)
    }
}
