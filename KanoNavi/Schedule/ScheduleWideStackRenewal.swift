/// When the wide month grid replaces its lazy stack after its weeks have
/// changed height.
///
/// A lazy stack goes on sizing the weeks it has not drawn at the heights it
/// drew others at before, so a scroll to a week can end up to half a week
/// off, where nothing moves it again. A new stack knows no such heights, but
/// takes about three times as long to draw as resizing the one there is. So
/// a change of height on its own, such as a zoomed window or a notice above
/// the grid, replaces the stack at once, and a run of them, such as dragging
/// a window's edge, once more when it is over.
nonisolated struct ScheduleWideStackRenewal {
    /// How long the weeks keep their height before a run of changes is over.
    static let restingTime = Duration.milliseconds(150)

    /// The number of the stack to show; a new number is a new stack.
    private(set) var stack = 0
    /// Whether the weeks have changed height again since this stack was new.
    private var isDue = false
    private var lastChange: ContinuousClock.Instant?

    /// Takes in a change of the weeks' height.
    mutating func changeHeight(at now: ContinuousClock.Instant = .now) {
        isDue = lastChange.map { now - $0 < Self.restingTime } == true
        lastChange = now
        if isDue == false {
            stack += 1
        }
    }

    /// Ends a run of changes. Returns whether that replaces the stack.
    mutating func finishRun() -> Bool {
        guard isDue else { return false }
        isDue = false
        stack += 1
        return true
    }
}
