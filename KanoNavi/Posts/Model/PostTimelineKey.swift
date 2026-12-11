import KanoNaviCore

/// One post timeline: what it lists, where it starts and whose items it
/// lists.
nonisolated struct PostTimelineKey: Hashable, Sendable {
    /// What the timeline lists: posts, replies, reposts or all of them.
    var kind: PostArchiveKind = .post
    /// The month the timeline starts at, or `nil` for the newest item.
    var start: ArchiveMonthKey?
    /// The account the API's `account` parameter narrows to, or `nil` for
    /// every item.
    var account: String?

    /// The query for one page of this timeline.
    func page(_ page: Int) -> PostTimelineQuery {
        PostTimelineQuery(kind: kind, start: start, account: account, page: page)
    }

    /// The same timeline for every account, whose pages count each
    /// account's items.
    var everyAccount: PostTimelineKey {
        PostTimelineKey(kind: kind, start: start)
    }
}
