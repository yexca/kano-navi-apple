import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The List mode's month, which a vertical drag moves with the finger, as in
/// Calendar: the month before sits above it and the month after below,
/// already drawn and indexed, so a drag only moves them. Past the threshold
/// it reports the month a release would show, for the header; on release it
/// settles on that month, or springs back, with the finger's speed, the area
/// growing or shrinking to the new month's weeks in the same motion. A drag
/// can start before it has settled: it catches the months where they are and
/// moves on from the month being settled on, so quick swipes each page.
///
/// While List turns into the grid it draws just the month on screen, as the
/// grid's month.
struct ScheduleMonthPager: View {
    let model: ScheduleModel
    /// The grid's zoom while List turns into or out of the grid.
    let expansion: ScheduleGridZoom?
    let contentLanguage: ContentLanguage
    /// The month a release would show, against the month on screen: -1, 0
    /// or 1.
    @Binding var preview: Int

    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    /// One week row's height in List, measured from the month on screen.
    @State private var rowHeight: CGFloat = 0
    /// How far a drag, or the settling after it, has moved the months.
    @State private var dragOffset: CGFloat = 0
    /// The month area's height while settling, moving to the new month's.
    @State private var settlingHeight: CGFloat?
    /// The page settling after a release, which a new drag catches.
    @State private var settling = ScheduleMonthSettling()
    /// Where the months are drawn, also while they settle.
    @State private var drawnOffset = ScheduleMonthDrawnOffset()
    /// Where the current drag found the months: 0 at rest.
    @State private var dragStart: CGFloat = 0
    /// Whether the current drag is vertical, decided when it starts.
    @State private var isVerticalDrag: Bool?

    private var isList: Bool { expansion == nil }

    var body: some View {
        let month = model.displayedMonth
        let months = isList ? [month.addingMonths(-1), month, month.addingMonths(1)] : [month]
        ZStack(alignment: .top) {
            ForEach(months, id: \.self) { page in
                monthView(page, isCurrent: page == month)
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
                        if isList, page == model.displayedMonth {
                            rowHeight = height / CGFloat(max(page.monthWeekLayout.count, 1))
                        }
                    }
                    .offset(y: position(of: page, from: month))
                    // The neighbours wait for the first measure to be placed.
                    .opacity(page == month || rowHeight > 0 ? 1 : 0)
            }
        }
        .modifier(ScheduleMonthOffset(offset: dragOffset, drawn: drawnOffset))
        .frame(height: areaHeight(for: month), alignment: .top)
        .clipped()
        .contentShape(.rect)
        .highPriorityGesture(drag, isEnabled: isList)
    }

    private func monthView(_ month: JapanDate, isCurrent: Bool) -> some View {
        let notice: ScheduleNotice? = isCurrent && expansion != nil ? model.notice : nil
        let selected = isCurrent ? model.selectedDate : selection(in: month)
        let pageAction: ((Int) -> Void)? = isCurrent ? { page($0, velocity: 0) } : nil
        return ScheduleMonthView(
            month: month, today: model.today, days: model.monthDays[month], notice: notice,
            zoom: expansion, showsLabel: expansion != nil, selectedDate: selected,
            contentLanguage: contentLanguage, action: { model.select($0) }, page: pageAction,
            retry: { Task { await model.refresh() } }
        )
        .equatable()
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The day a month selects when it is paged to: today in today's month,
    /// else its first day.
    private func selection(in month: JapanDate) -> JapanDate {
        model.today.isInSameMonth(as: month) ? model.today : month.firstOfMonth
    }

    // MARK: Geometry

    /// A month's height in List.
    private func height(of month: JapanDate) -> CGFloat {
        rowHeight * CGFloat(month.monthWeekLayout.count)
    }

    /// Where a month sits against the month on screen: the one before right
    /// above it, the one after right below.
    private func position(of month: JapanDate, from current: JapanDate) -> CGFloat {
        if month < current {
            -height(of: month)
        } else if month > current {
            height(of: current)
        } else {
            0
        }
    }

    /// Where a page `direction` months away settles.
    private func settledOffset(_ direction: Int) -> CGFloat {
        let month = model.displayedMonth
        return ScheduleMonthSwipe.settledOffset(
            direction: direction, height: height(of: month),
            previousHeight: height(of: month.addingMonths(-1)))
    }

    /// `offset`, kept to where a neighbour fills the area.
    private func clamped(_ offset: CGFloat) -> CGFloat {
        let month = model.displayedMonth
        return ScheduleMonthSwipe.clampedOffset(
            offset, height: height(of: month), previousHeight: height(of: month.addingMonths(-1)))
    }

    /// The month area's height: the month on screen's, or the one it is
    /// settling to; its own once measured, and natural outside List.
    private func areaHeight(for month: JapanDate) -> CGFloat? {
        guard isList, rowHeight > 0 else { return nil }
        return settlingHeight ?? height(of: month)
    }

    // MARK: Dragging

    private var drag: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                if isVerticalDrag == nil {
                    beginDrag(isVertical: abs(value.translation.height) > abs(value.translation.width))
                }
                guard isVerticalDrag == true, reducesMotion == false else { return }
                dragOffset = clamped(dragStart + value.translation.height)
                show(
                    ScheduleMonthSwipe.preview(
                        translation: value.translation.height, height: height(of: model.displayedMonth)))
            }
            .onEnded { value in
                defer { isVerticalDrag = nil }
                guard isVerticalDrag == true else { return }
                page(
                    ScheduleMonthSwipe.offset(
                        translation: value.translation.height,
                        predicted: value.predictedEndTranslation.height,
                        height: height(of: model.displayedMonth)),
                    velocity: value.velocity.height)
            }
    }

    /// Starts a drag from where the months are drawn, whatever is left of
    /// their settling.
    private func beginDrag(isVertical: Bool) {
        isVerticalDrag = isVertical
        guard isVertical, reducesMotion == false else { return }
        dragStart = clamped(catchSettling() ?? drawnOffset.value)
    }

    /// Shows the month a release would land on in the header.
    private func show(_ direction: Int) {
        guard direction != preview else { return }
        withAnimation(ScheduleMonthSwipe.headerAnimation) { preview = direction }
    }

    /// Pages `direction` months from wherever a drag left the months, with
    /// the finger's `velocity` in points a second: they slide on with it to
    /// the month after or before, or back to rest, the area fitting the new
    /// month's weeks in the same spring. Reduce Motion cross-fades.
    private func page(_ direction: Int, velocity: CGFloat) {
        if reducesMotion {
            preview = 0
            guard direction != 0 else { return }
            withAnimation(ScheduleModeSwitch.crossFadeAnimation) { model.showMonth(offset: direction) }
            return
        }
        catchSettling()
        let month = model.displayedMonth
        let target = settledOffset(direction)
        let spring = ScheduleMonthSwipe.settleAnimation(
            from: dragOffset, to: target, velocity: velocity)
        show(direction)
        let page = settling.begin(direction)
        withAnimation(spring, completionCriteria: .logicallyComplete) {
            dragOffset = target
            settlingHeight = height(of: month.addingMonths(direction))
        } completion: {
            if let direction = settling.end(page) {
                finishPage(direction, at: 0)
            }
        }
    }

    /// Ends the page that is settling, if any, for the drag or page that
    /// starts now, and returns the offset it left the months at.
    @discardableResult
    private func catchSettling() -> CGFloat? {
        guard let direction = settling.end() else { return nil }
        let offset = ScheduleMonthSwipe.caughtOffset(
            drawn: drawnOffset.value, target: settledOffset(direction))
        finishPage(direction, at: offset)
        return offset
    }

    /// Makes the month a page settles on the month on screen, `offset` from
    /// rest. It is drawn exactly where its neighbour was, so the swap shows
    /// no change.
    private func finishPage(_ direction: Int, at offset: CGFloat) {
        var swap = Transaction()
        swap.disablesAnimations = true
        withTransaction(swap) {
            if direction != 0 {
                model.showMonth(offset: direction)
            }
            dragOffset = offset
            settlingHeight = nil
            preview = 0
        }
    }
}
