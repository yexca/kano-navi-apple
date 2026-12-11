import Foundation
import KanoNaviCore

/// The timeline's items as it shows them, as the web board does: a post, an
/// own thread oldest post first, or the reposts one account made in a row
/// on one Japan day, newest first.
enum PostTimelineBlock: Equatable, Identifiable {
    /// A post, or the posts of an own thread, oldest first.
    case posts([PostCard])
    /// One account's reposts in a row on one Japan day, newest first.
    case reposts([PostRepostCard])

    /// The newest item's ID, so a page that brings a thread's start keeps
    /// the thread in place.
    var id: String {
        switch self {
        case .posts(let cards): cards.last?.id ?? ""
        case .reposts(let cards): cards.first?.id ?? ""
        }
    }

    /// The block's place on the timeline: a thread's first post's time, so
    /// a thread past midnight stays under the day it began, or its newest
    /// repost's.
    var date: Date {
        switch self {
        case .posts(let cards): cards.first?.publishedAt ?? .distantPast
        case .reposts(let cards): cards.first?.repostedAt ?? .distantPast
        }
    }

    /// The IDs of the items the block shows.
    var itemIDs: [String] {
        switch self {
        case .posts(let cards): cards.map(\.id)
        case .reposts(let cards): cards.map(\.id)
        }
    }

    /// Splits newest-first items into blocks, in their order. A post joins
    /// the block after it, as that block's new first post, when the block's
    /// first post answers it from the same account, neither promoted, so
    /// consecutive own posts each answering the one before read as one
    /// thread. A repost joins the block after it when the same account made
    /// it on the same Japan day.
    static func blocks(of items: [PostTimelineItem]) -> [PostTimelineBlock] {
        var blocks: [PostTimelineBlock] = []
        for item in items {
            switch (item, blocks.last) {
            case (.post(let card), .posts(var thread)?) where thread.first?.continues(card) == true:
                thread.insert(card, at: 0)
                blocks[blocks.count - 1] = .posts(thread)
            case (.repost(let card), .reposts(var run)?) where run.last.map({ card.follows($0) }) == true:
                run.append(card)
                blocks[blocks.count - 1] = .reposts(run)
            case (.post(let card), _):
                blocks.append(.posts([card]))
            case (.repost(let card), _):
                blocks.append(.reposts([card]))
            }
        }
        return blocks
    }
}

extension PostCard {
    /// Whether this post answers `older`, the own post before it, from the
    /// same account, neither promoted.
    func continues(_ older: PostCard) -> Bool {
        guard let replyToStatusID, replyToStatusID == older.id, isPromoted == false, older.isPromoted == false
        else { return false }
        return account.sameAccount(as: older.account)
    }
}

extension PostRepostCard {
    /// Whether this repost was made right after `newer` in the timeline by
    /// the same account on the same Japan day.
    func follows(_ newer: PostRepostCard) -> Bool {
        guard let account, let other = newer.account, account.lowercased() == other.lowercased() else {
            return false
        }
        return JapanDate.date(from: repostedAt) == JapanDate.date(from: newer.repostedAt)
    }
}

extension PostAccount {
    /// Whether two posts are by the same account, an X handle compared
    /// without case.
    func sameAccount(as other: PostAccount) -> Bool {
        switch (self, other) {
        case (.x(let handle), .x(let otherHandle)): handle.lowercased() == otherHandle.lowercased()
        case (.bilibili, .bilibili): true
        default: false
        }
    }
}
