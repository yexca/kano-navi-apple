import KanoNaviCore

/// How the phone layout's grid keeps the month it opens on or scrolls to at
/// the top while it settles.
///
/// The lazy stack places a month it has not drawn by the heights of the ones
/// it has, so it can move the grid by itself after a scroll: the month after
/// one of six weeks, as December 2026 is, ends up a week lower, under the
/// last week of the month before. The grid therefore looks where the month is
/// from frame to frame, and scrolls to it again whenever it is not at the
/// top, until it has stayed there.
///
/// It counts looks, not time: while the main thread is busy the grid gets
/// only a few looks in a second, and the last scroll may still be on its way
/// when the second is over.
///
/// An animated scroll to the month is left to end first: scrolling again
/// meanwhile would cut it short.
nonisolated struct ScheduleGridLanding {
    /// What the grid does after a look.
    enum Step: Equatable {
        /// Scroll to the month again, without animation.
        case scroll
        case wait
        /// The grid has settled, or the month cannot reach the top.
        case end
    }

    /// The time between two looks, about a frame.
    static let interval = Duration.milliseconds(16)
    /// The looks in a row that find the month at the top before the grid
    /// counts as settled: about a second, unless the main thread is busy.
    static let settledLooks = 60
    /// The most looks at a month that does not stay at the top, as the last
    /// months cannot.
    static let maximumLooks = 180
    /// The looks an animated scroll gets to begin. One that has nowhere to go
    /// never does.
    static let looksForScrollToBegin = 15
    /// The most looks an animated scroll gets to end, well over the time it
    /// takes, so that one that never ends does not hold the grid up.
    static let looksForScrollToEnd = 90

    let month: JapanDate
    private var looks = 0
    private var looksAtTop = 0
    private var looksBeforeScroll: Int
    private var looksWhileScrolling = 0

    /// - Parameter followsScroll: Whether an animated scroll to the month has
    ///   just been asked for.
    init(month: JapanDate, followsScroll: Bool = false) {
        self.month = month
        looksBeforeScroll = followsScroll ? Self.looksForScrollToBegin : 0
    }

    /// Takes in the month now at the top of the grid, if one is, and whether
    /// an animated scroll is moving the grid.
    mutating func look(monthAtTop: JapanDate?, isScrolling: Bool = false) -> Step {
        if isScrolling, looksWhileScrolling < Self.looksForScrollToEnd {
            looksBeforeScroll = 0
            looksWhileScrolling += 1
            return .wait
        }
        if looksBeforeScroll > 0, monthAtTop != month {
            looksBeforeScroll -= 1
            return .wait
        }
        looks += 1
        looksAtTop = monthAtTop == month ? looksAtTop + 1 : 0
        if looksAtTop >= Self.settledLooks || looks >= Self.maximumLooks { return .end }
        return looksAtTop == 0 ? .scroll : .wait
    }
}
