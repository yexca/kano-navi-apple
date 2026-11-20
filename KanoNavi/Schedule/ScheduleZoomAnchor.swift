import KanoNaviCore
import SwiftUI

/// The week a resize of the grid's rows keeps in place: the week under a
/// pinch's centre, or at the top when a level is chosen from the menu, and
/// where in it that point falls.
nonisolated struct ScheduleZoomAnchor: Equatable, Sendable {
    let week: ScheduleWeekID
    /// Where the point falls in the week, from 0 at its top to 1 at its
    /// bottom.
    let fraction: CGFloat
    /// The point's distance below the top of the scroll view, whose frame
    /// is the region between the pinned header and the tab bar.
    let location: CGFloat

    /// The week under `location` among `weeks`, the visible weeks' tops and
    /// heights below the top of the scroll view; the nearest week when the
    /// point falls between months.
    static func find(at location: CGFloat, in weeks: [(id: ScheduleWeekID, top: CGFloat, height: CGFloat)])
        -> Self?
    {
        let nearest = weeks.min { lhs, rhs in
            distance(of: location, from: lhs) < distance(of: location, from: rhs)
        }
        guard let nearest, nearest.height > 0 else { return nil }
        let fraction = min(max((location - nearest.top) / nearest.height, 0), 1)
        return ScheduleZoomAnchor(week: nearest.id, fraction: fraction, location: location)
    }

    private static func distance(
        of location: CGFloat, from week: (id: ScheduleWeekID, top: CGFloat, height: CGFloat)
    ) -> CGFloat {
        if location < week.top { return week.top - location }
        if location > week.top + week.height { return location - week.top - week.height }
        return 0
    }

    /// Where the week's top belongs at a row height: the point stays under
    /// `location`, the same fraction of the way down the week.
    func top(rowHeight: CGFloat) -> CGFloat {
        location - fraction * rowHeight
    }

    /// The unit point that scrolls the week to ``top(rowHeight:)`` in a
    /// scroll view `viewportHeight` tall. Scrolling to a view with an
    /// anchor lines up the same unit point of the view and of the scroll
    /// view, so a week `rowHeight` tall at `y` places its top at
    /// `y * (viewportHeight - rowHeight)`; `y` falls outside 0...1 when the
    /// week reaches past the top or the bottom.
    func unitPoint(rowHeight: CGFloat, viewportHeight: CGFloat) -> UnitPoint {
        let room = viewportHeight - rowHeight
        guard abs(room) > 1 else { return .top }
        return UnitPoint(x: 0.5, y: top(rowHeight: rowHeight) / room)
    }
}
