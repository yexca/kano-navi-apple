import CoreGraphics

/// What a grid day draws for its entries at a row height, as iPhone Calendar
/// does as its month is pinched: dots in short rows, bars in taller ones,
/// then one title line per entry, more of them as the row grows. Folds to
/// dots at accessibility text sizes, where bars and titles no longer fit.
nonisolated enum ScheduleGridMarks: Equatable, Sendable {
    case dots
    case bars
    /// Title lines; the last of them is "+n" when the day has more.
    case titles(lines: Int)

    /// The shortest row, at the default text size, that draws bars.
    static let barsHeight: CGFloat = 84
    /// The shortest row, at the default text size, that draws titles.
    static let titlesHeight: CGFloat = 108
    /// The room a day's number and padding take from a row.
    static let reservedHeight: CGFloat = 38
    /// One title line with the space under it.
    static let titleLineHeight: CGFloat = 17
    /// The dots or bars a day draws, "+n" included.
    static let markCapacity = 4

    /// The marks for a row `height` points tall at the default text size.
    init(rowHeight height: CGFloat, foldsToDots: Bool = false) {
        if foldsToDots || height < Self.barsHeight {
            self = .dots
        } else if height < Self.titlesHeight {
            self = .bars
        } else {
            let lines = Int(((height - Self.reservedHeight) / Self.titleLineHeight).rounded(.down))
            self = .titles(lines: max(lines, 1))
        }
    }

    /// The entries a day draws and the count it folds into "+n".
    func marks(forEntryCount count: Int) -> (shown: Int, more: Int) {
        switch self {
        case .dots, .bars: Self.marks(forEntryCount: count, capacity: Self.markCapacity)
        case .titles(let lines): Self.marks(forEntryCount: count, capacity: lines)
        }
    }

    /// The entries drawn and folded into "+n" when a day has room for
    /// `capacity` marks. A day over capacity gives one place to "+n", so it
    /// never grows.
    static func marks(forEntryCount count: Int, capacity: Int) -> (shown: Int, more: Int) {
        guard count > capacity else { return (count, 0) }
        let shown = max(capacity - 1, 0)
        return (shown, count - shown)
    }
}
