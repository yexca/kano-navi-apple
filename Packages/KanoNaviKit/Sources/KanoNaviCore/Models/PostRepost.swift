import Foundation

/// An own account's repost in the post archive, dated by the repost.
public struct PostRepost: Codable, Equatable, Sendable {
    /// `repost-<account>-<status ID>`.
    public var id: String
    /// The reposting account as the archive's account list spells it.
    public var accountHandle: String?
    public var accountURL: URL?
    public var repostedAt: Date
    /// `true` when X no longer has the repost; missing for every other one.
    public var deletedOnX: Bool?
    public var status: PostStatus

    public init(
        id: String, accountHandle: String?, accountURL: URL? = nil, repostedAt: Date, deletedOnX: Bool? = nil,
        status: PostStatus
    ) {
        self.id = id
        self.accountHandle = accountHandle
        self.accountURL = accountURL
        self.repostedAt = repostedAt
        self.deletedOnX = deletedOnX
        self.status = status
    }

    enum CodingKeys: String, CodingKey {
        case kind, id, accountHandle
        case accountURL = "accountUrl"
        case repostedAt, deletedOnX, status
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        accountHandle = try container.decodeIfPresent(String.self, forKey: .accountHandle)
        accountURL = try container.decodeIfPresent(URL.self, forKey: .accountURL)
        repostedAt = try container.decode(Date.self, forKey: .repostedAt)
        deletedOnX = try container.decodeIfPresent(Bool.self, forKey: .deletedOnX)
        status = try container.decode(PostStatus.self, forKey: .status)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("repost", forKey: .kind)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(accountHandle, forKey: .accountHandle)
        try container.encodeIfPresent(accountURL, forKey: .accountURL)
        try container.encode(repostedAt, forKey: .repostedAt)
        try container.encodeIfPresent(deletedOnX, forKey: .deletedOnX)
        try container.encode(status, forKey: .status)
    }
}
