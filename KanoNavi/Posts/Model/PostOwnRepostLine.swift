import Foundation
import KanoNaviCore

/// One own account's repost of an own post, named under the post.
struct PostOwnRepostLine: Equatable, Identifiable {
    /// The reposting account's handle without `@`.
    var account: String
    var repostedAt: Date
    /// X no longer has the repost.
    var isDeletedOnX: Bool

    var id: String { account.lowercased() + "-" + repostedAt.ISO8601Format() }

    init(repost: PostOwnRepost) {
        account =
            repost.accountHandle.hasPrefix("@")
            ? String(repost.accountHandle.dropFirst()) : repost.accountHandle
        repostedAt = repost.repostedAt
        isDeletedOnX = repost.deletedOnX == true
    }
}
