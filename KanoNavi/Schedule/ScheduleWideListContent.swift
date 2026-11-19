import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The wide layout's List mode: the month as the phone layout's List draws
/// it, with the selected day circled and today in Berry, in a column on the leading side, and
/// the month's entries day by day filling the rest (see
/// ``ScheduleWideAgenda``). Clicking a day selects it and scrolls the
/// entries to it.
struct ScheduleWideListContent: View {
    let model: ScheduleModel
    let contentLanguage: ContentLanguage

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ScheduleWeekdayRow()
                    .padding(.vertical, 6)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                ScheduleHairline()
                ScrollView {
                    ScheduleMonthView(
                        month: model.displayedMonth, today: model.today,
                        days: model.monthDays[model.displayedMonth], notice: nil, style: .list,
                        showsLabel: false, selectedDate: model.selectedDate, contentLanguage: contentLanguage,
                        action: { model.select($0) }, page: model.showMonth(offset:), retry: {}
                    )
                    .equatable()
                    .tint(.berry)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .containerRelativeFrame(.horizontal) { width, _ in
                min(max(width * 0.38, 260), 400)
            }
            Divider()
            ScheduleWideAgenda(
                month: model.displayedMonth, days: model.monthDays[model.displayedMonth],
                selectedDate: model.selectedDate, today: model.today, isLoading: model.isLoading,
                contentLanguage: contentLanguage, refresh: model.refresh
            )
            .frame(maxWidth: .infinity)
        }
    }
}
