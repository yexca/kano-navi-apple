import Foundation
import Testing

@testable import KanoNavi

/// The grid's zoom levels: what a day draws at each row height, where a
/// pinch settles, how far it stretches, and the level an older saved mode
/// opens on.
struct ScheduleGridLevelTests {
    // MARK: Thresholds

    @Test(arguments: [
        (ScheduleGridLevel.compact, ScheduleGridMarks.dots), (.stacked, .bars), (.details, .titles(lines: 4)),
        (.detailsMore, .titles(lines: 7)), (.tall, .titles(lines: 11)), (.tallest, .titles(lines: 16)),
    ])
    func eachLevelDrawsItsMarks(_ level: ScheduleGridLevel, _ marks: ScheduleGridMarks) {
        #expect(ScheduleGridMarks(rowHeight: level.rowHeight) == marks)
    }

    @Test func marksChangeOnlyAtTheThresholds() {
        #expect(ScheduleGridMarks(rowHeight: 83.9) == .dots)
        #expect(ScheduleGridMarks(rowHeight: 84) == .bars)
        #expect(ScheduleGridMarks(rowHeight: 107.9) == .bars)
        #expect(ScheduleGridMarks(rowHeight: 108) == .titles(lines: 4))
        // Each further line needs its own height.
        #expect(ScheduleGridMarks(rowHeight: 38 + 17 * 5 - 0.1) == .titles(lines: 4))
        #expect(ScheduleGridMarks(rowHeight: 38 + 17 * 5) == .titles(lines: 5))
    }

    @Test(arguments: ScheduleGridLevel.allCases)
    func accessibilityTextSizesFoldEveryLevelToDots(_ level: ScheduleGridLevel) {
        #expect(ScheduleGridMarks(rowHeight: level.rowHeight, foldsToDots: true) == .dots)
    }

    @Test(arguments: [
        (ScheduleGridMarks.dots, 4, 4, 0), (.dots, 5, 3, 2), (.bars, 0, 0, 0), (.bars, 9, 3, 6),
        (.titles(lines: 4), 4, 4, 0), (.titles(lines: 4), 5, 3, 2), (.titles(lines: 11), 9, 9, 0),
    ])
    func dayShowsWhatFitsAndFoldsTheRestIntoMore(
        _ marks: ScheduleGridMarks, _ count: Int, _ shown: Int, _ more: Int
    ) {
        let shape = marks.marks(forEntryCount: count)

        #expect(shape.shown == shown)
        #expect(shape.more == more)
    }

    @Test func narrowDayGivesUpMarksBeforeTheCount() {
        #expect(ScheduleGridMarks.marks(forEntryCount: 5, capacity: 2) == (1, 4))
        #expect(ScheduleGridMarks.marks(forEntryCount: 3, capacity: 1).shown == 0)
    }

    // MARK: Snapping

    @Test(arguments: ScheduleGridLevel.allCases)
    func levelHeightsSettleOnThemselves(_ level: ScheduleGridLevel) {
        #expect(ScheduleGridLevel.nearest(to: level.rowHeight) == level)
        #expect(ScheduleGridLevel.settled(height: level.rowHeight, scaleVelocity: 0) == level)
    }

    @Test func releaseSettlesOnTheNearestLevelByRatio() {
        // Compact 70 and Stacked 96 meet at about 82.
        #expect(ScheduleGridLevel.nearest(to: 81) == .compact)
        #expect(ScheduleGridLevel.nearest(to: 83) == .stacked)
        #expect(ScheduleGridLevel.nearest(to: 20) == .compact)
        #expect(ScheduleGridLevel.nearest(to: 900) == .tallest)
    }

    @Test func quickFlickCarriesOnToTheNextLevel() {
        let height: CGFloat = 104  // nearer Stacked than Details

        #expect(ScheduleGridLevel.settled(height: height, scaleVelocity: 0) == .stacked)
        #expect(ScheduleGridLevel.settled(height: height, scaleVelocity: 3) == .details)
        #expect(ScheduleGridLevel.settled(height: height, scaleVelocity: -3) == .stacked)
        // However fast, a flick carries about one level.
        #expect(
            ScheduleGridLevel.settled(height: ScheduleGridLevel.compact.rowHeight, scaleVelocity: 50)
                == .stacked)
    }

    // MARK: Stretching

    @Test func rowsFollowTheFingersBetweenTheLevels() {
        #expect(ScheduleGridLevel.stretched(from: 70, scale: 2) == 140)
        #expect(ScheduleGridLevel.stretched(from: 164, scale: 0.5) == 82)
    }

    @Test func rowsResistPastTheFirstAndLastLevels() {
        let range = ScheduleGridLevel.stretchRange
        let far = ScheduleGridLevel.stretched(from: 320, scale: 10)
        let further = ScheduleGridLevel.stretched(from: 320, scale: 20)
        let short = ScheduleGridLevel.stretched(from: 70, scale: 0.05)

        #expect(far > range.upperBound)
        #expect(further > far)
        #expect(further < range.upperBound * 1.15)
        #expect(short < range.lowerBound)
        #expect(short > range.lowerBound / 1.15)
    }

    // MARK: Saved values

    @Test(arguments: [
        (ScheduleMode.compact, ScheduleGridLevel.compact), (.stacked, .stacked), (.details, .details),
        (.list, .compact),
    ])
    func eachNamedModeChoosesItsLevel(_ mode: ScheduleMode, _ level: ScheduleGridLevel) {
        #expect(ScheduleGridLevel(mode: mode) == level)
    }

    @Test(arguments: [
        (ScheduleGridLevel.compact, ScheduleMode.compact), (.stacked, .stacked), (.details, .details),
        (.detailsMore, .details), (.tall, .details), (.tallest, .details),
    ])
    func eachLevelChecksItsNamedMode(_ level: ScheduleGridLevel, _ mode: ScheduleMode) {
        #expect(level.mode == mode)
    }

    @Test(
        arguments: [
            // A mode saved before levels were kept opens on its own level.
            ("stacked", nil, ScheduleGridLevel.stacked), ("details", nil, .details),
            ("compact", nil, .compact),
            // A pinch past Details is kept under Details.
            ("details", 4, .tall), ("details", 5, .tallest),
            // A level that is not one of the mode's gives way to the mode.
            ("details", 0, .details), ("compact", 3, .compact), ("details", 99, .details),
            // List keeps the grid's level for when it comes back.
            ("list", 3, .detailsMore), ("list", nil, .compact), (nil, nil, .compact), ("agenda", 1, .stacked),
        ] as [(String?, Int?, ScheduleGridLevel)])
    func savedValuesOpenOnALevel(_ mode: String?, _ level: Int?, _ expected: ScheduleGridLevel) throws {
        let suiteName = "ScheduleGridLevelTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { UserDefaults().removePersistentDomain(forName: suiteName) }
        defaults.set(mode, forKey: AppSettings.scheduleModeKey)
        defaults.set(level, forKey: AppSettings.scheduleGridLevelKey)

        #expect(ScheduleGridLevel.restored(from: defaults) == expected)
    }
}
