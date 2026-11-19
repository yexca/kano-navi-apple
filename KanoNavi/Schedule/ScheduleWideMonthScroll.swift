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
/// Motion.
struct ScheduleWideMonthScroll: View {
    let model: ScheduleModel
    let contentLanguage: ContentLanguage
    let scrollRequest: ScheduleWideScrollRequest?
    let select: (JapanDate) -> Void
    /// Moves a month back or on, for VoiceOver.
    let page: (Int) -> Void

    @State private var weeks: [ScheduleWideWeek]
    @State private var position: ScrollPosition
    @State private var viewportHeight: CGFloat = 0
    @State private var cellWidth: CGFloat = 0
    /// The month this view last named from the weeks in view, so a change
    /// of the model's month made elsewhere can be told apart.
    @State private var browsedMonth: JapanDate?
    /// The week the grid opens on, or is first scrolled to, until it is in
    /// view.
    @State private var landingWeek: JapanDate?
    /// The first week in view, kept at the top when the weeks change height.
    @State private var topWeek: JapanDate?
    @State private var metrics = ScheduleWideCellMetrics()
    @ScaledMetric(relativeTo: .caption) private var minimumTimedWidth = 104.0
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let scrolling = CalendarMonthScrolling.platform
    /// The weeks that fill the space.
    static let visibleWeeks: CGFloat = 5

    init(
        model: ScheduleModel, contentLanguage: ContentLanguage, scrollRequest: ScheduleWideScrollRequest?,
        select: @escaping (JapanDate) -> Void, page: @escaping (Int) -> Void
    ) {
        self.model = model
        self.contentLanguage = contentLanguage
        self.scrollRequest = scrollRequest
        self.select = select
        self.page = page
        let weeks = Self.weeks(for: model.browsableMonths)
        _weeks = State(initialValue: weeks)
        let start = ScheduleWideWeek.row(containing: model.displayedMonth, in: weeks)
        _position = State(initialValue: ScrollPosition(id: start?.id ?? model.displayedMonth, anchor: .top))
        _landingWeek = State(initialValue: start?.id)
        _browsedMonth = State(initialValue: model.displayedMonth)
    }

    var body: some View {
        let rowHeight = rowHeight
        VStack(spacing: 0) {
            ScheduleWeekdayRow(isWide: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .padding(.bottom, 4)
            // The weeks appear once the space and the cells are measured, so
            // they are laid out at their final height from the start and the
            // grid opens on the right week.
            Color.clear
                .overlay {
                    if isMeasured {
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
        .onChange(of: rowHeight) {
            // A resized window keeps the week at the top in place.
            guard let topWeek else { return }
            position.scrollTo(id: topWeek, anchor: .top)
        }
        .onChange(of: model.browsableMonths) { _, months in
            weeks = Self.weeks(for: months)
        }
        .onChange(of: scrollRequest) { _, request in
            guard let request else { return }
            scroll(to: request.date, animated: true)
        }
        .onChange(of: model.displayedMonth) { _, month in
            // A link or the List mode moved to another month.
            guard month != browsedMonth else { return }
            browsedMonth = month
            let date = model.selectedDate.isInSameMonth(as: month) ? model.selectedDate : month
            scroll(to: date, animated: true)
        }
        .onChange(of: minimumTimedWidth, initial: true) { _, width in
            metrics.minimumTimedWidth = width
        }
    }

    private func grid(rowHeight: CGFloat) -> some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                let context = rowContext(rowHeight: rowHeight)
                ForEach(weeks) { week in
                    row(week, context: context)
                        .frame(height: rowHeight)
                }
            }
            .scrollTargetLayout()
        }
        .scrollPosition($position, anchor: .top)
        .scrollTargetBehavior(ScheduleWeekSnapping(rowHeight: rowHeight, isEnabled: scrolling.snapsToWeeks))
        .scrollIndicators(.hidden)
        // A week counts as in view once half of it shows.
        .onScrollTargetVisibilityChange(idType: JapanDate.self, threshold: 0.5) { ids in
            browse(visible: ids)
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

    /// What every row reads, gathered once per update.
    private struct RowContext {
        let periods: [ScheduleSalePeriod]
        let drawsBars: Bool
        let metrics: ScheduleWideCellMetrics
    }

    private func rowContext(rowHeight: CGFloat) -> RowContext {
        var cellMetrics = metrics
        cellMetrics.cellSize = CGSize(width: cellWidth, height: rowHeight)
        let drawsBars = dynamicTypeSize.isAccessibilitySize == false
        let periods = drawsBars ? ScheduleSalePeriod.merged(model.monthDays.values.map(\.salePeriods)) : []
        return RowContext(periods: periods, drawsBars: drawsBars, metrics: cellMetrics)
    }

    private func row(_ week: ScheduleWideWeek, context: RowContext) -> some View {
        let bars = context.drawsBars ? ScheduleWideBar.bars(of: context.periods, in: week.days) : []
        let barEntries = Set(bars.flatMap(\.period.entryIDs))
        let month = model.displayedMonth
        let today = model.today
        let selected = model.selectedDate
        return ScheduleWideWeekRow(
            week: week,
            entries: week.days.map { day in
                guard let day else { return [] }
                return model.entries(on: day).filter { barEntries.contains($0.id) == false }
            },
            bars: bars, today: week.contains(today) ? today : nil,
            selectedDate: week.contains(selected) ? selected : nil,
            isInMonth: week.days.map { day in
                scrolling.runsWeeksAcrossMonths == false || day?.isInSameMonth(as: month) ?? true
            },
            metrics: context.metrics, contentLanguage: contentLanguage, select: select, page: page
        )
        .equatable()
    }

    /// Names the month filling most of the weeks in view as the model's
    /// month as the grid scrolls. Until the grid has landed on the week it
    /// opened on, the weeks it passes on the way do not count.
    private func browse(visible ids: [JapanDate]) {
        if let landing = landingWeek {
            guard ids.contains(landing) else { return }
            landingWeek = nil
        }
        topWeek = ids.min()
        let visible = Set(ids)
        guard let month = ScheduleWideWeek.dominantMonth(of: weeks.filter { visible.contains($0.id) })
        else { return }
        guard month != browsedMonth else { return }
        browsedMonth = month
        model.browse(to: month)
    }

    private func scroll(to date: JapanDate, animated: Bool) {
        guard let week = ScheduleWideWeek.row(containing: date, in: weeks) else { return }
        // Before the grid has landed, the week scrolled to is where it lands.
        if landingWeek != nil {
            landingWeek = week.id
        }
        withAnimation(animated && reducesMotion == false ? .smooth(duration: 0.35) : nil) {
            position.scrollTo(id: week.id, anchor: .top)
        }
    }

    /// A day number and an entry line, hidden, measured so each cell knows
    /// how many lines fit under its number at the current text size, and
    /// the grid's width over seven.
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
            cellWidth = width / 7
        }
        .accessibilityHidden(true)
    }

    private static func weeks(for months: [JapanDate]) -> [ScheduleWideWeek] {
        guard let first = months.first, let last = months.last else { return [] }
        return ScheduleWideWeek.rows(
            from: first, through: last,
            runsAcrossMonths: CalendarMonthScrolling.platform.runsWeeksAcrossMonths)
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
