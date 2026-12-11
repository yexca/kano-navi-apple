import Foundation

/// An own account's repost of an own post, dated by the repost.
public struct PostOwnRepost: Codable, Equatable, Sendable {
    /// The reposting account as the archive's account list spells it.
    public var accountHandle: String
    public var repostedAt: Date
    /// `true` when X no longer has the repost; missing for every other one.
    public var deletedOnX: Bool?

    public init(accountHandle: String, repostedAt: Date, deletedOnX: Bool? = nil) {
        self.accountHandle = accountHandle
        self.repostedAt = repostedAt
        self.deletedOnX = deletedOnX
    }
}
