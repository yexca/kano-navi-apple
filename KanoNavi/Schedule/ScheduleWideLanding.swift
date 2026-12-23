import KanoNaviCore
import SwiftUI

/// The week at the top of the wide month grid, and how the grid keeps it
/// there.
///
/// The grid's lazy stack sizes the weeks it has not drawn at the heights it
/// drew others at before, so after the weeks change height it can move by
/// itself to weeks months away, at once or during the next scroll to a week.
/// While the grid settles, the weeks in view therefore name no month and are
/// not the ones to keep until the week that belongs at the top is there, and
/// the grid scrolls to it again. Someone scrolling the grid ends that. The
/// week then still counts as at the top when it is up to half its height off;
/// ``ScheduleWideStackRenewal`` lines it up.
nonisolated struct ScheduleWideLanding {
    /// What the grid does next.
    enum Step: Equatable {
        case wait
        /// Scroll to the week again, without animation.
        case scroll(to: JapanDate)
        /// Name the month filling most of these weeks, the ones in view.
        case name([JapanDate])
    }

    /// The most scrolls made again to bring a week to the top.
    static let maximumRetries = 8
    /// How long the grid may move by itself after a scroll to a week or a
    /// change of height.
    static let settlingTime = Duration.seconds(1)

    /// The first week in view, or the one a scroll is bringing to the top.
    private(set) var topWeek: JapanDate?
    /// The week a scroll is bringing to the top, until it is there.
    private var destination: JapanDate?
    private var isAnimating = false
    /// Whether the grid is moving, but not on its way to a week.
    private(set) var isScrolledByHand = false
    private var settlesUntil: ContinuousClock.Instant?
    private var retries = 0
    private var lastScroll = 0
    private var weeksInView: [JapanDate] = []

    /// Starts a scroll that brings `week` to the top and returns its number,
    /// for ``end(_:lastWeek:at:)`` once its animation is over.
    @discardableResult
    mutating func begin(_ week: JapanDate, isAnimated: Bool, at now: ContinuousClock.Instant = .now) -> Int {
        lastScroll += 1
        topWeek = week
        isAnimating = isAnimated
        isScrolledByHand = false
        settle(at: now)
        return lastScroll
    }

    /// Ends the animation of `scroll`, unless another scroll has begun or the
    /// weeks have changed height since. `lastWeek` is the grid's last week.
    mutating func end(
        _ scroll: Int, lastWeek: JapanDate?, at now: ContinuousClock.Instant = .now
    ) -> Step {
        guard scroll == lastScroll, isAnimating else { return .wait }
        isAnimating = false
        settlesUntil = now + Self.settlingTime
        return next(lastWeek: lastWeek)
    }

    /// Takes in the weeks in view as they change. The ones an animated scroll
    /// passes do not count, not even its destination: the grid can show it
    /// for a moment before the animation starts.
    mutating func see(
        _ weeks: [JapanDate], lastWeek: JapanDate?, at now: ContinuousClock.Instant = .now
    ) -> Step {
        weeksInView = weeks
        guard isAnimating == false else { return .wait }
        // A grid with no weeks in view is laying itself out again.
        if isScrolledByHand == false, isSettling(at: now) || weeks.isEmpty {
            destination = topWeek
        }
        return next(lastWeek: lastWeek)
    }

    /// The week to scroll to when the weeks have changed height.
    mutating func changeHeight(at now: ContinuousClock.Instant = .now) -> JapanDate? {
        isAnimating = false
        weeksInView = []
        settle(at: now)
        return destination
    }

    /// Follows the grid's scroll phase. A finger, a wheel, or an animation
    /// that is not a scroll to a week, such as VoiceOver's, takes over the
    /// grid.
    mutating func enter(_ phase: ScrollPhase, at now: ContinuousClock.Instant = .now) -> Step {
        switch phase {
        case .interacting: break
        case .animating where isAnimating == false && isSettling(at: now) == false: break
        case .idle where isScrolledByHand:
            isScrolledByHand = false
            settlesUntil = nil
            return .wait
        default: return .wait
        }
        isScrolledByHand = true
        settlesUntil = nil
        isAnimating = false
        guard destination != nil else { return .wait }
        destination = nil
        return next(lastWeek: nil)
    }

    private mutating func settle(at now: ContinuousClock.Instant) {
        destination = topWeek
        retries = 0
        settlesUntil = now + Self.settlingTime
    }

    private func isSettling(at now: ContinuousClock.Instant) -> Bool {
        settlesUntil.map { now < $0 } == true
    }

    private mutating func next(lastWeek: JapanDate?) -> Step {
        if let destination, hasReached(destination, lastWeek: lastWeek) == false,
            retries < Self.maximumRetries
        {
            retries += 1
            return .scroll(to: destination)
        }
        destination = nil
        guard let first = weeksInView.min() else { return .wait }
        topWeek = first
        return .name(weeksInView)
    }

    /// Whether `week` is at the top. The last weeks cannot reach it, nor may
    /// one while someone scrolls the grid: there, being in view is enough.
    private func hasReached(_ week: JapanDate, lastWeek: JapanDate?) -> Bool {
        guard weeksInView.contains(week) else { return false }
        return isScrolledByHand || weeksInView.min() == week || lastWeek.map(weeksInView.contains) == true
    }
}
