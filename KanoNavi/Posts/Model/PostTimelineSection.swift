import KanoNaviCore

/// One Japan month of the post timeline and its blocks, newest first.
struct PostTimelineSection: Equatable, Identifiable {
    var month: ArchiveMonthKey
    var blocks: [PostTimelineBlock]

    var id: String { month.rawValue }

    /// The blocks grouped by the Japan month of their place on the timeline,
    /// in the blocks' order; a month met again later joins its first
    /// section, so each month is listed once.
    static func grouping(_ blocks: [PostTimelineBlock]) -> [PostTimelineSection] {
        var sections: [PostTimelineSection] = []
        var positions: [ArchiveMonthKey: Int] = [:]
        for block in blocks {
            let month = ArchiveMonthKey(containing: JapanDate.date(from: block.date))
            if let position = positions[month] {
                sections[position].blocks.append(block)
            } else {
                positions[month] = sections.count
                sections.append(PostTimelineSection(month: month, blocks: [block]))
            }
        }
        return sections
    }

    /// The `id` of the first of `sections`, in their order, that lists a
    /// block in `visible`, or `nil` when none does.
    static func topID(of sections: [PostTimelineSection], visible: [TimelineSlot]) -> String? {
        TimelineSlot.topSectionID(of: sections.map(\.id), visible: visible)
    }
}
