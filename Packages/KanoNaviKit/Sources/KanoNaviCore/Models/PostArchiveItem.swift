import Foundation

/// One item of a post archive page: a post (a reply included), or an own
/// account's repost, which the API marks with `kind: "repost"`.
public enum PostArchiveItem: Codable, Equatable, Sendable {
    case post(Post)
    case repost(PostRepost)

    /// The item's ID: the post's, or the repost's `repost-<account>-<status>`.
    public var id: String {
        switch self {
        case .post(let post): post.id
        case .repost(let repost): repost.id
        }
    }

    /// The item's post, or `nil` for a repost.
    public var post: Post? {
        if case .post(let post) = self { return post }
        return nil
    }

    /// When the item takes its place on the timeline: a post's publication,
    /// or the repost.
    public var date: Date {
        switch self {
        case .post(let post): post.publishedAt
        case .repost(let repost): repost.repostedAt
        }
    }

    private enum KindKey: String, CodingKey {
        case kind
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: KindKey.self)
        if try container.decodeIfPresent(String.self, forKey: .kind) == "repost" {
            self = .repost(try PostRepost(from: decoder))
        } else {
            self = .post(try Post(from: decoder))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .post(let post): try post.encode(to: encoder)
        case .repost(let repost): try repost.encode(to: encoder)
        }
    }
}
