import KanoNaviCore
import SwiftUI

/// Names the model's month in the navigation bar and reads it and the months
/// around it as it changes. It reads the month itself, so a change of month
/// redraws this modifier rather than the screen it is applied to.
struct ScheduleMonthTracking: ViewModifier {
    let model: ScheduleModel

    @Environment(\.locale) private var locale

    func body(content: Content) -> some View {
        let month = model.displayedMonth
        content
            .navigationTitle(Text(verbatim: month.monthTitle(locale: locale)))
            .task(id: month) {
                await model.loadMonths(around: month)
            }
    }
}
