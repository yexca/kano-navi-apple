import Foundation
import KanoNaviCore

@testable import KanoNavi

/// Synthetic post records in the API's JSON shape, decoded with the API's
/// own decoder. URLs use the reserved `example.com` domain.
enum PostFixtures {
    static func json(
        id: String, source: String = "x", handle: String? = "synthetic", text: String = "Synthetic post",
        media: [[String: Any]] = [], mediaURL: String? = nil, mediaStatus: String = "none",
        quote: [String: Any]? = nil, promoted: Bool? = nil, repostedBy: [String]? = nil,
        deletedOnX: Bool? = nil, publishedAt: String = "2026-11-10T01:00:00Z", kind: String? = nil,
        replyToStatusID: String? = nil, replyTo: [String: Any]? = nil, ownReposts: [[String: Any]]? = nil
    ) -> [String: Any] {
        var post: [String: Any] = [
            "id": id,
            "source": source,
            "accountHandle": handle ?? NSNull(),
            "accountUrl": NSNull(),
            "publishedAt": publishedAt,
            "text": text,
            "url": "https://example.com/post/" + id,
            "media": media,
            "mediaUrl": mediaURL ?? NSNull(),
            "mediaStatus": mediaStatus,
            "sourceLanguage": "ja",
        ]
        post["quote"] = quote
        post["promoted"] = promoted
        post["repostedBy"] = repostedBy
        post["deletedOnX"] = deletedOnX
        post["kind"] = kind
        post["replyToStatusId"] = replyToStatusID
        post["replyTo"] = replyTo
        post["ownReposts"] = ownReposts
        return post
    }

    /// A shown status: a reply's parent or a reposted one.
    static func status(
        id: String = "S1", unavailable: Bool = false, name: String? = "Friend",
        handle: String? = "friend_example",
        avatar: String? = nil, text: String? = "Status", publishedAt: String? = "2026-11-09T21:00:00Z",
        media: [[String: Any]] = [], deletedOnX: Bool? = nil
    ) -> [String: Any] {
        var status: [String: Any] = [
            "id": id, "authorHandle": handle ?? NSNull(), "authorName": name ?? NSNull(),
            "authorAvatarUrl": avatar ?? NSNull(), "text": text ?? NSNull(),
            "publishedAt": publishedAt ?? NSNull(),
            "url": "https://example.com/post/" + id, "unavailable": unavailable, "media": media,
            "quote": NSNull(),
        ]
        status["deletedOnX"] = deletedOnX
        return status
    }

    /// An own account's repost of `status`.
    static func repost(
        account: String = "kano_example", repostedAt: String = "2026-11-10T03:00:00Z",
        status: [String: Any] = status(), deletedOnX: Bool? = nil
    ) -> [String: Any] {
        var repost: [String: Any] = [
            "kind": "repost", "id": "repost-\(account)-\(status["id"] ?? "")", "accountHandle": account,
            "accountUrl": "https://example.com/" + account, "repostedAt": repostedAt, "status": status,
        ]
        repost["deletedOnX"] = deletedOnX
        return repost
    }

    /// An archive item, a post or a repost, decoded with the API's decoder.
    static func item(_ json: [String: Any]) throws -> PostArchiveItem {
        let data = try JSONSerialization.data(withJSONObject: json)
        return try JSONDecoder.kanoNavi().decode(PostArchiveItem.self, from: data)
    }

    /// An archive item as the timeline shows it.
    @MainActor static func timelineItem(_ json: [String: Any]) throws -> PostTimelineItem {
        switch try item(json) {
        case .post(let post): .post(PostCard(post: post, accountAvatars: nil, profileAvatarURL: nil))
        case .repost(let repost): .repost(PostRepostCard(repost: repost))
        }
    }

    /// - Parameters:
    ///   - kind: The media's `kind`; `nil` leaves the field out.
    ///   - videoURL: The media's `videoUrl`; `nil` leaves the field out.
    static func media(
        _ id: String, status: String = "ready", url: String? = nil, kind: String? = nil,
        videoURL: String? = nil
    ) -> [String: Any] {
        var media: [String: Any] = [
            "id": id, "status": status, "url": url ?? "https://example.com/media/" + id, "width": 96,
            "height": 64,
        ]
        media["kind"] = kind
        media["videoUrl"] = videoURL
        return media
    }

    static func quote(
        unavailable: Bool = false, name: String? = nil, handle: String? = "quoted", text: String? = "Quoted",
        media: [[String: Any]] = [], deletedOnX: Bool? = nil
    ) -> [String: Any] {
        var quote: [String: Any] = [
            "id": "Q1", "authorHandle": handle ?? NSNull(), "authorName": name ?? NSNull(),
            "text": text ?? NSNull(), "publishedAt": "2026-11-09T21:00:00Z",
            "url": "https://example.com/post/Q1", "unavailable": unavailable, "media": media,
        ]
        quote["deletedOnX"] = deletedOnX
        return quote
    }

    static func post(_ json: [String: Any]) throws -> Post {
        let data = try JSONSerialization.data(withJSONObject: json)
        return try JSONDecoder.kanoNavi().decode(Post.self, from: data)
    }

    @MainActor static func card(
        _ json: [String: Any], accountAvatars: [String: URL?]? = nil, profileAvatarURL: URL? = nil
    ) throws -> PostCard {
        PostCard(post: try post(json), accountAvatars: accountAvatars, profileAvatarURL: profileAvatarURL)
    }
}
