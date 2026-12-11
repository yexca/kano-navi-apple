import KanoNaviCore

/// One page of a post timeline.
nonisolated struct PostTimelineQuery: Hashable, Sendable {
    var kind: PostArchiveKind = .post
    /// The month the timeline starts at, or `nil` for the newest item.
    var start: ArchiveMonthKey?
    var account: String?
    var page: Int

    /// The timeline this page belongs to.
    var key: PostTimelineKey {
        PostTimelineKey(kind: kind, start: start, account: account)
    }
}
