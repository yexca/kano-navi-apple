import Foundation

/// A level the phone layout's grid rests on, as in iPhone Calendar, where a
/// vertical pinch steps the month from dots to bars to titles and on to
/// taller rows. The week row's height is the one variable; what a day draws
/// follows from it (see ``ScheduleGridMarks``). The mode menu names three
/// levels; a pinch reaches all six. Kept under
/// ``AppSettings/scheduleGridLevelKey``.
nonisolated enum ScheduleGridLevel: Int, CaseIterable, Comparable, Sendable {
    /// A colored dot per entry.
    case compact
    /// A colored bar per entry.
    case stacked
    /// One title line per entry.
    case details
    /// Room for more title lines.
    case detailsMore
    /// Taller rows.
    case tall
    /// Taller still.
    case tallest

    /// The week row's height at the default text size; text sizes scale it.
    var rowHeight: CGFloat {
        switch self {
        case .compact: 70
        case .stacked: 96
        case .details: 120
        case .detailsMore: 164
        case .tall: 232
        case .tallest: 320
        }
    }

    /// The menu's named mode the level checks: Compact and Stacked by name,
    /// Details for every level of titles.
    var mode: ScheduleMode {
        switch self {
        case .compact: .compact
        case .stacked: .stacked
        case .details, .detailsMore, .tall, .tallest: .details
        }
    }

    /// The level a named mode chooses; List leaves the grid at Compact.
    init(mode: ScheduleMode) {
        switch mode {
        case .list, .compact: self = .compact
        case .stacked: self = .stacked
        case .details: self = .details
        }
    }

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    /// The level to show for a saved mode and a saved level: the saved level
    /// when it belongs to the mode, as after a pinch past Details; else the
    /// mode's own level, as for a mode saved before levels were kept or
    /// chosen by name. In List, the saved level, for the grid to come back to.
    static func restored(mode: ScheduleMode, savedLevel: Int?) -> Self {
        let saved = savedLevel.flatMap(Self.init(rawValue:))
        guard mode.isGrid else { return saved ?? .compact }
        if let saved, saved.mode == mode { return saved }
        return Self(mode: mode)
    }

    /// The level kept in `defaults` for the mode kept there.
    static func restored(from defaults: UserDefaults) -> Self {
        let mode = defaults.string(forKey: AppSettings.scheduleModeKey).flatMap(ScheduleMode.init(rawValue:))
        let level = defaults.object(forKey: AppSettings.scheduleGridLevelKey) as? Int
        return restored(mode: mode ?? .defaultMode, savedLevel: level)
    }

    /// The level nearest a row height, measured by ratio, so a level
    /// twice as tall as another is as far from it either way.
    static func nearest(to height: CGFloat) -> Self {
        guard height > 0 else { return .compact }
        return allCases.min { lhs, rhs in
            abs(log(height / lhs.rowHeight)) < abs(log(height / rhs.rowHeight))
        } ?? .compact
    }

    /// The level a pinch lets go of settles on: the nearest to where the
    /// rows would be a moment later at the pinch's speed, `velocity` being
    /// the change in scale per second, so a quick flick carries on to the
    /// next level.
    static func settled(height: CGFloat, scaleVelocity velocity: CGFloat) -> Self {
        let carry = max(min(velocity * projection, maximumCarry), -maximumCarry)
        return nearest(to: height * exp(carry))
    }

    /// How far ahead a release looks, in seconds.
    private static let projection: CGFloat = 0.08
    /// The most a flick carries the height, by ratio: past the middle to
    /// the next level, never on to the one after.
    private static let maximumCarry: CGFloat = 0.2

    /// The narrowest and widest a pinch may take the rows before they
    /// resist: a little past the first and last levels.
    static let stretchRange: ClosedRange<CGFloat> =
        (ScheduleGridLevel.compact.rowHeight * 0.85)...(ScheduleGridLevel.tallest.rowHeight * 1.15)

    /// A row height for a pinch scaling `start` by `scale`, following the
    /// fingers within ``stretchRange`` and resisting more and more past it.
    static func stretched(from start: CGFloat, scale: CGFloat) -> CGFloat {
        let height = start * max(scale, 0.01)
        let range = stretchRange
        if height > range.upperBound {
            return range.upperBound * resisted(height / range.upperBound)
        }
        if height < range.lowerBound {
            return range.lowerBound / resisted(range.lowerBound / height)
        }
        return height
    }

    /// A ratio past a limit, damped so it approaches 1.15 at most.
    private static func resisted(_ ratio: CGFloat) -> CGFloat {
        let limit = log(1.15)
        return exp(limit * (1 - exp(-log(ratio) / limit)))
    }
}
