import Observation
import SwiftUI

/// The phone layout grid's zoom: the level its rows rest on and their
/// height now, which follows a pinch between levels, with what each day
/// draws at that height.
///
/// Week rows read ``rowHeight`` alone, so a pinch changes their height
/// without redrawing a day; days read ``marks``, which changes only at the
/// thresholds between dots, bars and each further title line. Heights are
/// at the default text size; rows scale them with the text.
@MainActor
@Observable
final class ScheduleGridZoom {
    /// The level the rows rest on, or settle on after a pinch.
    private(set) var level: ScheduleGridLevel
    /// The rows' height now.
    private(set) var rowHeight: CGFloat
    /// What a day draws at ``rowHeight``.
    private(set) var marks: ScheduleGridMarks
    /// Whether a pinch is under way.
    private(set) var isPinching = false
    /// Whether days draw dots at any height, at accessibility text sizes.
    private(set) var foldsToDots: Bool

    /// The rows' height when the pinch began.
    @ObservationIgnored private var pinchStart: CGFloat = 0

    init(level: ScheduleGridLevel, foldsToDots: Bool = false) {
        self.level = level
        rowHeight = level.rowHeight
        self.foldsToDots = foldsToDots
        marks = ScheduleGridMarks(rowHeight: level.rowHeight, foldsToDots: foldsToDots)
    }

    /// Rests the rows on `level`. The height animates with the caller's
    /// transaction; the marks cross-fade.
    func rest(on level: ScheduleGridLevel) {
        self.level = level
        isPinching = false
        rowHeight = level.rowHeight
        updateMarks()
    }

    /// Begins a pinch from the height on screen.
    func beginPinch() {
        pinchStart = rowHeight
        isPinching = true
    }

    /// Stretches the rows by a pinch's `scale` since it began.
    func stretch(by scale: CGFloat) {
        guard isPinching else { return }
        rowHeight = ScheduleGridLevel.stretched(from: pinchStart, scale: scale)
        updateMarks()
    }

    /// The level a pinch let go of at `scaleVelocity` settles on.
    func settlingLevel(scaleVelocity: CGFloat) -> ScheduleGridLevel {
        ScheduleGridLevel.settled(height: rowHeight, scaleVelocity: scaleVelocity)
    }

    /// Folds days to dots, or lets them draw bars and titles again, at
    /// once, as the text size changes.
    func setFoldsToDots(_ folds: Bool) {
        guard folds != foldsToDots else { return }
        foldsToDots = folds
        updateMarks(animated: false)
    }

    /// Changes the marks only when they differ, with a short cross-fade,
    /// so a pinch redraws days only at the thresholds.
    private func updateMarks(animated: Bool = true) {
        let marks = ScheduleGridMarks(rowHeight: rowHeight, foldsToDots: foldsToDots)
        guard marks != self.marks else { return }
        var transaction = Transaction(animation: animated ? Self.marksAnimation : nil)
        transaction.disablesAnimations = animated == false
        withTransaction(transaction) {
            self.marks = marks
        }
    }

    /// The cross-fade between what days draw.
    static let marksAnimation = Animation.easeInOut(duration: 0.15)
}
