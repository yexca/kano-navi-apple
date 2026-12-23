/// Where the reader is in an article, kept without redrawing it, so a change
/// of the languages shown can put the block being read back at the top.
///
/// The change lays the article out again, and the blocks then on screen may
/// be reported before the change itself is handled. What was on screen
/// before it is kept apart for that.
final class LineBlogReadingPlace {
    /// The header's place, before the first block.
    nonisolated static let header = -1
    /// The place of what follows the last block.
    nonisolated static let footer = Int.max

    /// The header, blocks and footer on screen, and the languages they were
    /// laid out with.
    private var visible: [Int] = []
    private var display: LineBlogTranslationDisplay?
    /// What was on screen with the languages shown before these.
    private var visibleBefore: [Int] = []

    /// Notes the header, blocks and footer on screen, by position.
    func see(_ positions: [Int], in display: LineBlogTranslationDisplay) {
        if display != self.display {
            visibleBefore = visible
            self.display = display
        }
        visible = positions
    }

    /// The block at the top of the screen before the languages changed to
    /// `display`, or `nil` when the header was still in sight.
    func topBlock(beforeChangeTo display: LineBlogTranslationDisplay) -> Int? {
        if display != self.display {
            // Nothing was reported since the change.
            visibleBefore = visible
            self.display = display
        }
        guard let top = visibleBefore.min(), top != Self.header else { return nil }
        return top
    }
}
