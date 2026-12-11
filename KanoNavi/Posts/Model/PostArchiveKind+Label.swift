import KanoNaviCore
import SwiftUI

extension PostArchiveKind {
    /// The kinds in the order the Kind menu lists them.
    static let menuOrder: [PostArchiveKind] = [.post, .reply, .repost, .all]

    /// The kind's name in the Kind menu.
    var label: LocalizedStringResource {
        switch self {
        case .post: .Posts.kindPosts
        case .reply: .Posts.kindReplies
        case .repost: .Posts.kindReposts
        case .all: .Archive.all
        }
    }

    /// The kind's symbol in the Kind menu.
    var symbol: String {
        switch self {
        case .post: "text.bubble"
        case .reply: "arrowshape.turn.up.left"
        case .repost: "arrow.2.squarepath"
        case .all: ArchiveFilterMenu.allSymbol
        }
    }

    /// What the timeline says when it lists nothing, for every account or
    /// for one.
    func emptyNote(forAccount: Bool) -> LocalizedStringResource {
        switch (self, forAccount) {
        case (.reply, false): .Posts.repliesEmpty
        case (.reply, true): .Posts.accountRepliesEmpty
        case (.repost, false): .Posts.repostsEmpty
        case (.repost, true): .Posts.accountRepostsEmpty
        case (_, false): .Posts.timelineEmpty
        case (_, true): .Posts.accountEmpty
        }
    }
}
