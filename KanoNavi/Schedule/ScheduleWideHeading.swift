import SwiftUI

/// The wide layout's fixed header: the model's month and, when that month is
/// not a fresh read, its notice. It reads both itself, so scrolling into
/// another month redraws only the header.
struct ScheduleWideHeading: View {
    let model: ScheduleModel
    let retry: () -> Void

    var body: some View {
        ScheduleMonthHeader(month: model.displayedMonth)
        if let notice = model.notice {
            ScheduleStatusNotice(notice: notice, retry: retry)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
