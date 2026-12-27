import KanoNaviCore
import SwiftUI

/// Where the grid's months are, kept as the grid scrolls, so a pinch can
/// find the week under its centre and the grid can name the month in view:
/// the first whose weeks reach below the top third of the grid, so a
/// month's last week passing under the header does not name it, at any row
/// height. A plain class, not observed: writing to it never redraws a view.
@MainActor
final class ScheduleGridGeometry {
    /// Each month's weeks, by the month's first day, in the scroll view's
    /// coordinate space.
    private var weekBlocks: [JapanDate: CGRect] = [:]
    /// The height of the scroll view, whose frame is the visible region
    /// below the pinned header and above the tab bar.
    var viewportHeight: CGFloat = 0 {
        didSet { scheduleMonthInView() }
    }
    /// Called when the month in view changes.
    var onMonthInView: (JapanDate?) -> Void = { _ in }
    private var monthInView: JapanDate?
    /// The month whose top is the top of the scroll view, if one is.
    private(set) var monthAtTop: JapanDate?
    private var isMonthInViewScheduled = false

    /// How far down the grid, as a share of its height, the month in view
    /// is read.
    static let monthLine: CGFloat = 0.3

    func setWeeks(of month: JapanDate, frame: CGRect) {
        weekBlocks[month] = frame
        scheduleMonthInView()
    }

    func setMonth(_ month: JapanDate, isAtTop: Bool) {
        if isAtTop {
            monthAtTop = month
        } else if monthAtTop == month {
            monthAtTop = nil
        }
    }

    func removeMonth(_ month: JapanDate) {
        weekBlocks[month] = nil
        setMonth(month, isAtTop: false)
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
        weekBlocks.filter { $0.value.maxY > line && $0.value.minY < viewportHeight }.keys.min()
    }

    /// The weeks on screen, with their tops measured from the top of the
    /// scroll view.
    func visibleWeeks() -> [(id: ScheduleWeekID, top: CGFloat, height: CGFloat)] {
        var weeks: [(id: ScheduleWeekID, top: CGFloat, height: CGFloat)] = []
        for (month, frame) in weekBlocks {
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
