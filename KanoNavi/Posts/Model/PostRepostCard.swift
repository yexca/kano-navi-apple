import Foundation
import KanoNaviCore

/// An own account's repost as the timeline shows it: who reposted, when,
/// and the reposted status.
struct PostRepostCard: Equatable, Identifiable {
    var id: String
    /// The reposting account's handle without `@`, or `nil` when unknown.
    var account: String?
    var repostedAt: Date
    /// X no longer has the repost itself.
    var isDeletedOnX: Bool
    var status: PostStatusCard

    init(repost: PostRepost) {
        id = repost.id
        account = repost.accountHandle.map { $0.hasPrefix("@") ? String($0.dropFirst()) : $0 }
            .flatMap { $0.isEmpty ? nil : $0 }
        repostedAt = repost.repostedAt
        isDeletedOnX = repost.deletedOnX == true
        status = PostStatusCard(status: repost.status)
    }
}
