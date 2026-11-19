import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The wide layout's Month mode: the weekday row over months that page
/// vertically one at a time, each filling the space (see
/// ``ScheduleWideMonthPage``). A trackpad or scroll wheel on a Mac and a
/// swipe on an iPad move to the month before or after, and settle on a
/// whole month. The month on a page is the model's month, so the toolbar,
/// the View menu and the header follow it.
struct ScheduleWideMonthPages: View {
    let model: ScheduleModel
    let contentLanguage: ContentLanguage
    let select: (JapanDate) -> Void

    /// The month on the page, kept in step with the model's month.
    @State private var scrolledMonth: JapanDate?
    @State private var pageSize: CGSize = .zero
    @State private var metrics = ScheduleWideCellMetrics()
    @ScaledMetric(relativeTo: .caption) private var minimumTimedWidth = 104.0
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    init(model: ScheduleModel, contentLanguage: ContentLanguage, select: @escaping (JapanDate) -> Void) {
        self.model = model
        self.contentLanguage = contentLanguage
        self.select = select
        _scrolledMonth = State(initialValue: model.displayedMonth)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScheduleWeekdayRow(isWide: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .padding(.bottom, 4)
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(model.browsableMonths, id: \.self) { month in
                        page(month)
                            .containerRelativeFrame([.horizontal, .vertical])
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $scrolledMonth)
            .scrollIndicators(.hidden)
            // A page is the scroll view's whole height, so paging lands on
            // whole months; the last week may run under the home indicator.
            .ignoresSafeArea(.container, edges: .bottom)
            .onGeometryChange(for: CGSize.self, of: \.size) { size in
                pageSize = size
            }
            .background {
                samples
            }
        }
        .onChange(of: scrolledMonth) { _, month in
            guard let month, month != model.displayedMonth else { return }
            model.showMonth(month)
        }
        .onChange(of: model.displayedMonth) { _, month in
            guard scrolledMonth != month else { return }
            withAnimation(reducesMotion ? nil : .smooth(duration: 0.35)) {
                scrolledMonth = month
            }
        }
        .onChange(of: minimumTimedWidth, initial: true) { _, width in
            metrics.minimumTimedWidth = width
        }
    }

    private func page(_ month: JapanDate) -> some View {
        ScheduleWideMonthPage(
            month: month, today: model.today, selectedDate: model.selectedDate,
            previousDays: model.monthDays[month.addingMonths(-1)], days: model.monthDays[month],
            nextDays: model.monthDays[month.addingMonths(1)], metrics: metrics, pageSize: pageSize,
            contentLanguage: contentLanguage, select: select, page: model.showMonth(offset:)
        )
        .equatable()
    }

    /// A day number and an entry line, hidden, measured so each cell knows
    /// how many lines fit under its number at the current text size.
    private var samples: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScheduleWideDayNumber(date: model.today, isToday: false, isSelected: false)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
                    metrics.headerHeight = height
                }
            ScheduleWideEntryLine.heightSample
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
                    metrics.lineHeight = height
                }
        }
        .fixedSize()
        .hidden()
        .accessibilityHidden(true)
    }
}
