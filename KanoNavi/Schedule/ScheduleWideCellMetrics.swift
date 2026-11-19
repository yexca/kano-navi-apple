import CoreGraphics

/// The sizes of the wide month grid's cells, measured once from sample
/// rows, so each cell knows how many entry lines it has room for.
nonisolated struct ScheduleWideCellMetrics: Equatable {
    /// One cell's size: the grid's width over seven, and its height over
    /// the month's weeks.
    var cellSize: CGSize = .zero
    /// The day number row at the top of a cell.
    var headerHeight: CGFloat = 0
    /// One entry line.
    var lineHeight: CGFloat = 0
    /// The narrowest cell that shows an entry's time beside its title.
    var minimumTimedWidth: CGFloat = .infinity

    /// The room between entry lines.
    static let lineSpacing: CGFloat = 1
    /// The padding around a cell's content.
    static let padding: CGFloat = 4

    /// Whether entry lines show their time beside the title.
    var showsTimes: Bool {
        cellSize.width >= minimumTimedWidth
    }

    /// How many entry lines, "+n" included, fit under the day number; at
    /// least one, so a short cell still names its count.
    var lineCapacity: Int {
        Self.lineCapacity(
            cellHeight: cellSize.height, headerHeight: headerHeight, lineHeight: lineHeight)
    }

    /// The entries a cell draws as lines and the count it folds into "+n",
    /// when `capacity` lines are left under the row's bars and `hiddenBars`
    /// bars on the day have no lane. "+n" takes the last line.
    static func lines(entryCount: Int, hiddenBars: Int, capacity: Int) -> (shown: Int, more: Int) {
        let room = max(capacity, 1)
        let total = entryCount + hiddenBars
        let shown = total > room ? min(room - 1, entryCount) : entryCount
        return (shown, total - shown)
    }

    static func lineCapacity(cellHeight: CGFloat, headerHeight: CGFloat, lineHeight: CGFloat) -> Int {
        guard lineHeight > 0 else { return 1 }
        let room = cellHeight - headerHeight - padding * 2 + lineSpacing
        return max(Int((room / (lineHeight + lineSpacing)).rounded(.down)), 1)
    }
}
