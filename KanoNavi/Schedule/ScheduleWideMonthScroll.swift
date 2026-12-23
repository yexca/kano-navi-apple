import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The wide layout's Month mode: the weekday row over weeks that scroll
/// freely, as in Calendar on a Mac or an iPad (see
/// ``CalendarMonthScrolling``). Each week is a fifth of the space, so about
/// five weeks fill it. The month filling most of the weeks in view is the
/// model's month, which names the header, sets which days are dimmed, and is
/// read with the months beside it.
///
/// ‹ Today ›, the View menu commands and links bring a day's week to the top
/// through a ``ScheduleWideScrollRequest``, without animation under Reduce
/// Motion. ``ScheduleWideLanding`` keeps that week there.
struct ScheduleWideMonthScroll: View {
    let model: ScheduleModel
    let contentLanguage: ContentLanguage
    let scrollRequest: ScheduleWideScrollRequest?
    /// Moves a month back or on, for VoiceOver.
    let page: (Int) -> Void

    /// The rows of the months the grid can show, built when those months
    /// change rather than on every update.
    @State private var weeks = ScheduleWideWeekRows.empty
    @State private var position = ScrollPosition(idType: JapanDate.self)
    @State private var viewportHeight: CGFloat = 0
    @State private var cellWidth: CGFloat = 0
    /// The month this view last named from the weeks in view, so a change
    /// of the model's month made elsewhere can be told apart.
    @State private var browsedMonth: JapanDate?
    /// The week at the top, or on its way there.
    @State private var landing = ScheduleWideLanding()
    /// The week height the grid last kept its top week for.
    @State private var settledRowHeight: CGFloat = 0
    /// The lazy stack of weeks, replaced as they change height.
    @State private var renewal = ScheduleWideStackRenewal()
    @State private var metrics = ScheduleWideCellMetrics()
    @ScaledMetric(relativeTo: .caption) private var minimumTimedWidth = 104.0
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    private let scrolling = CalendarMonthScrolling.platform
    /// The weeks that fill the space.
    static let visibleWeeks: CGFloat = 5
    /// Where a scroll to a week puts it: at the top, its leading edge on the
    /// grid's. A Mac window's scroll view reaches under the sidebar, wider
    /// than the weeks; a centred anchor would line the week up with that
    /// wider frame, which the drawing ignores but clicks follow, so every
    /// click would land half the sidebar's width to the right of what is
    /// drawn.
    static let weekAnchor = UnitPoint.topLeading

    init(
        model: ScheduleModel, contentLanguage: ContentLanguage, scrollRequest: ScheduleWideScrollRequest?,
        page: @escaping (Int) -> Void
    ) {
        self.model = model
        self.contentLanguage = contentLanguage
        self.scrollRequest = scrollRequest
        self.page = page
    }

    var body: some View {
        let rowHeight = rowHeight
        VStack(spacing: 0) {
            ScheduleWeekdayRow(isWide: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .padding(.bottom, 4)
            // The weeks appear once they are built and the space and the
            // cells are measured, so they are laid out at their final height
            // from the start and the grid opens on the right week.
            Color.clear
                .overlay {
                    if isMeasured, weeks.rows.isEmpty == false {
                        grid(rowHeight: rowHeight)
                    }
                }
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
                    viewportHeight = height
                }
                .background {
                    samples
                }
        }
        .onChange(of: isMeasured ? rowHeight : nil, initial: true) { oldHeight, height in
            // A resized window or text size, or a notice that comes or goes
            // above the grid, keeps the week at the top in place, or the one
            // a scroll is bringing there.
            guard let height else { return }
            settledRowHeight = height
            if oldHeight != nil {
                renewal.changeHeight()
            }
            keepTopWeek()
        }
        .task(id: rowHeight) {
            try? await Task.sleep(for: ScheduleWideStackRenewal.restingTime)
            // Someone scrolling by now keeps the stack under the finger.
            guard Task.isCancelled == false, landing.isScrolledByHand == false, renewal.finishRun()
            else { return }
            keepTopWeek()
        }
        .onChange(of: model.browsableMonths, initial: true) { _, months in
            weeks = ScheduleWideWeekRows(months: months, runsAcrossMonths: scrolling.runsWeeksAcrossMonths)
            placeOnFirstAppearance()
        }
        .onChange(of: scrollRequest) { _, request in
            guard let request else { return }
            scroll(to: request.date)
        }
        // A link or the List mode moved to another month.
        .modifier(
            ScheduleWideMonthFollower(model: model, browsedMonth: $browsedMonth) { date in
                scroll(to: date)
            }
        )
        .onChange(of: minimumTimedWidth, initial: true) { _, width in
            metrics.minimumTimedWidth = width
        }
    }

    private func grid(rowHeight: CGFloat) -> some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                let cellMetrics = cellMetrics(rowHeight: rowHeight)
                ForEach(weeks.rows) { week in
                    row(week, metrics: cellMetrics)
                        .frame(height: rowHeight)
                }
            }
            .scrollTargetLayout()
            .id(renewal.stack)
        }
        .scrollPosition($position, anchor: Self.weekAnchor)
        .scrollTargetBehavior(ScheduleWeekSnapping(rowHeight: rowHeight, isEnabled: scrolling.snapsToWeeks))
        .scrollIndicators(.hidden)
        // A week counts as in view once half of it shows.
        .onScrollTargetVisibilityChange(idType: JapanDate.self, threshold: 0.5) { ids in
            browse(visible: ids)
        }
        .onScrollPhaseChange { _, phase in
            take(landing.enter(phase))
        }
    }

    /// Whether the space, a day number, an entry line and a column have
    /// been measured.
    private var isMeasured: Bool {
        viewportHeight > 0 && metrics.headerHeight > 0 && metrics.lineHeight > 0 && cellWidth > 0
    }

    /// A week's height: a fifth of the space, and never less than a day
    /// number and two lines.
    private var rowHeight: CGFloat {
        let minimum =
            metrics.headerHeight + 2 * (metrics.lineHeight + ScheduleWideCellMetrics.lineSpacing)
            + ScheduleWideCellMetrics.padding * 2
        guard viewportHeight > 0 else { return max(minimum, 120) }
        return max((viewportHeight / Self.visibleWeeks).rounded(.down), minimum)
    }

    /// How many weeks are at least half in view with one at the top.
    private var weeksInView: Int {
        max(1, Int((viewportHeight / rowHeight).rounded()))
    }

    /// Every cell's sizes, worked out once per update.
    private func cellMetrics(rowHeight: CGFloat) -> ScheduleWideCellMetrics {
        var cellMetrics = metrics
        cellMetrics.cellSize = CGSize(width: cellWidth, height: rowHeight)
        return cellMetrics
    }

    private func row(_ week: ScheduleWideWeek, metrics: ScheduleWideCellMetrics) -> some View {
        ScheduleWideWeekHost(
            model: model, week: week,
            entries: week.days.map { day in day.map(model.entries(on:)) ?? [] },
            runsWeeksAcrossMonths: scrolling.runsWeeksAcrossMonths, metrics: metrics,
            contentLanguage: contentLanguage, page: page)
    }

    /// Opens the grid on the week of the model's month. Done here rather
    /// than in the initializer, which runs on every update of the screen
    /// above, so that screen never depends on the month.
    private func placeOnFirstAppearance() {
        guard browsedMonth == nil, let start = weeks.row(containing: model.displayedMonth)?.id else { return }
        position = ScrollPosition(id: start, anchor: Self.weekAnchor)
        landing.begin(start, isAnimated: false)
        browsedMonth = model.displayedMonth
    }

    /// Scrolls back to the week at the top after a change of height.
    private func keepTopWeek() {
        guard let week = landing.changeHeight() else { return }
        position.scrollTo(id: week, anchor: Self.weekAnchor)
    }

    /// Names the month filling most of the weeks in view as the model's
    /// month as the grid scrolls, except for the weeks it passes on the way
    /// to one (see ``ScheduleWideLanding``).
    private func browse(visible ids: [JapanDate]) {
        // Weeks seen while the rows change height are where the old layout
        // put them, not the week at the top.
        guard rowHeight == settledRowHeight else { return }
        take(landing.see(ids, lastWeek: weeks.rows.last?.id))
    }

    private func take(_ step: ScheduleWideLanding.Step) {
        switch step {
        case .wait:
            break
        case .scroll(let week):
            position.scrollTo(id: week, anchor: Self.weekAnchor)
        case .name(let ids):
            name(weeks.rows(withIDs: ids))
        }
    }

    /// Makes the month filling most of `rows` the model's month.
    private func name(_ rows: [ScheduleWideWeek]) {
        guard let month = ScheduleWideWeek.dominantMonth(of: rows), month != browsedMonth else { return }
        browsedMonth = month
        model.browse(to: month)
    }

    /// Scrolls the week of `date` to the top and names the month it brings
    /// into view at once, so another ‹ or › goes on from there.
    private func scroll(to date: JapanDate) {
        guard let week = weeks.row(containing: date) else { return }
        let scroll = landing.begin(week.id, isAnimated: reducesMotion == false)
        name(weeks.rows(from: week.id, count: weeksInView))
        withAnimation(reducesMotion ? nil : .smooth(duration: 0.35), completionCriteria: .removed) {
            position.scrollTo(id: week.id, anchor: Self.weekAnchor)
        } completion: {
            take(landing.end(scroll, lastWeek: weeks.rows.last?.id))
        }
    }

    /// A day number and an entry line, hidden, measured so each cell knows
    /// how many lines fit under its number at the current text size, and
    /// the grid's width over seven.
    private var samples: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScheduleWideDayNumber(date: model.today, isToday: false)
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
            cellWidth = width / 7
        }
        .accessibilityHidden(true)
    }
}

/// Settles a scroll with a whole week at the top, where the platform's
/// Calendar does.
private struct ScheduleWeekSnapping: ScrollTargetBehavior {
    let rowHeight: CGFloat
    let isEnabled: Bool

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        guard isEnabled, rowHeight > 0 else { return }
        target.rect.origin.y = (target.rect.origin.y / rowHeight).rounded() * rowHeight
    }
}
