import KanoNaviCore
import SwiftUI

/// Where the grid's months are, kept as the grid scrolls, so a pinch can
/// find the week under its centre and the grid can name the month in view:
/// the first whose weeks reach below the top third of the grid, so a
/// month's last week passing under the header does not name it, at any row
/// height. A plain class, not observed: writing to it never redraws a view.
@MainActor
final class ScheduleGridGeometry {
    /// A month's weeks in the scroll view's coordinate space, and the number
    /// of the report that placed them there.
    private struct WeekBlock {
        let frame: CGRect
        var report: Int
    }

    /// Each month's weeks as last reported, by the month's first day, kept
    /// for the months off screen too: SwiftUI reports only changes, so a
    /// month that comes back to where it was reports nothing. See
    /// ``placedWeeks``.
    private var weekBlocks: [JapanDate: WeekBlock] = [:]
    private var lastReport = 0
    /// The months that last reported their top at the top of the scroll view,
    /// kept as the weeks are.
    private var monthsReportedAtTop: Set<JapanDate> = []
    private var monthsOffScreen: Set<JapanDate> = []
    /// The height of the scroll view, whose frame is the visible region
    /// below the pinned header and above the tab bar.
    var viewportHeight: CGFloat = 0 {
        didSet { scheduleMonthInView() }
    }
    /// Called when the month in view changes.
    var onMonthInView: (JapanDate?) -> Void = { _ in }
    private var monthInView: JapanDate?
    private var isMonthInViewScheduled = false
    /// Whether the grid has landed on the month it opened on or scrolled to
    /// (see ``ScheduleGridLanding``). Until then, the months it passes do not
    /// count as the month in view.
    var hasLanded = false
    /// Whether an animated scroll is moving the grid.
    var isScrolling = false

    /// How far down the grid, as a share of its height, the month in view
    /// is read.
    static let monthLine: CGFloat = 0.3

    /// The month whose top is the top of the scroll view, if one is.
    var monthAtTop: JapanDate? {
        placedWeeks.keys.filter(monthsReportedAtTop.contains).min()
    }

    /// The weeks of each month on screen where they are now.
    ///
    /// When the lazy stack moves the grid by itself, a month it moves off
    /// screen may report neither its new place nor that it is gone. Months
    /// follow one another, so a place that does not fit one reported later is
    /// such an old one, and is left out.
    private var placedWeeks: [JapanDate: CGRect] {
        var placed: [JapanDate: CGRect] = [:]
        let blocks = weekBlocks.filter { monthsOffScreen.contains($0.key) == false }
        for (month, block) in blocks.sorted(by: { $0.value.report > $1.value.report }) {
            let fits = placed.allSatisfy { other, frame in
                month < other ? block.frame.maxY <= frame.minY + 1 : block.frame.minY >= frame.maxY - 1
            }
            if fits {
                placed[month] = block.frame
            }
        }
        return placed
    }

    func setWeeks(of month: JapanDate, frame: CGRect) {
        lastReport += 1
        weekBlocks[month] = WeekBlock(frame: frame, report: lastReport)
        monthsOffScreen.remove(month)
        scheduleMonthInView()
    }

    func setMonth(_ month: JapanDate, isAtTop: Bool) {
        if isAtTop {
            monthsReportedAtTop.insert(month)
        } else {
            monthsReportedAtTop.remove(month)
        }
    }

    /// Takes in a month that has come on screen: until it reports another
    /// place, it is where it last was.
    func showMonth(_ month: JapanDate) {
        guard monthsOffScreen.remove(month) != nil else { return }
        lastReport += 1
        weekBlocks[month]?.report = lastReport
        scheduleMonthInView()
    }

    func hideMonth(_ month: JapanDate) {
        monthsOffScreen.insert(month)
        scheduleMonthInView()
    }

    /// Works out the month in view once the months on screen have all
    /// reported where they are this turn, and reports it if it changed.
    private func scheduleMonthInView() {
        guard isMonthInViewScheduled == false else { return }
        isMonthInViewScheduled = true
        Task { @MainActor in
            isMonthInViewScheduled = false
            let month = month(at: viewportHeight * Self.monthLine)
            guard month != monthInView else { return }
            monthInView = month
            onMonthInView(month)
        }
    }

    /// The first month whose weeks reach below `line`, a distance from the
    /// top of the scroll view.
    func month(at line: CGFloat) -> JapanDate? {
        placedWeeks.filter { $0.value.maxY > line && $0.value.minY < viewportHeight }.keys.min()
    }

    /// The weeks on screen, with their tops measured from the top of the
    /// scroll view.
    func visibleWeeks() -> [(id: ScheduleWeekID, top: CGFloat, height: CGFloat)] {
        var weeks: [(id: ScheduleWeekID, top: CGFloat, height: CGFloat)] = []
        for (month, frame) in placedWeeks {
            let layout = month.monthWeekLayout
            guard layout.isEmpty == false, frame.height > 0 else { continue }
            let height = frame.height / CGFloat(layout.count)
            for (index, week) in layout.enumerated() {
                let top = frame.minY + CGFloat(index) * height
                guard top + height > 0, top < viewportHeight,
                    let first = week.lazy.compactMap(\.self).first
                else { continue }
                weeks.append((ScheduleWeekID(firstDay: first), top, height))
            }
        }
        return weeks
    }
}
