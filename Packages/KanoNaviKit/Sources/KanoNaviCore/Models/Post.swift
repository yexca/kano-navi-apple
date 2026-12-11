import Foundation

public struct Post: Codable, Equatable, Sendable {
    public var id: String
    public var source: String
    public var accountHandle: String?
    public var accountURL: URL?
    public var publishedAt: Date
    public var text: String
    public var url: URL
    public var media: [MediaItem]
    public var mediaURL: URL?
    public var mediaStatus: String
    public var likes: Int?
    public var reposts: Int?
    public var replies: Int?
    public var type: String?
    public var translations: Translations?
    public var sourceLanguage: String?
    public var quote: PostQuote?
    /// Another account's status promoted onto the board, not Kano's own: a
    /// related account's, or one her accounts reposted.
    public var promoted: Bool?
    /// The own X accounts that reposted a promoted post, as handles without
    /// `@`, first sighting first; empty or missing for every other post.
    public var repostedBy: [String]?
    /// `true` when X no longer has the post; missing for every other post.
    public var deletedOnX: Bool?
    /// Post archive reads only: `reply` for an own reply to another
    /// account, `post` for any other post; missing elsewhere.
    public var kind: PostKind?
    /// Post archive reads only: an own X post's parent status ID, which
    /// links the posts of an own thread.
    public var replyToStatusID: String?
    /// Post archive reads only: an own X post's thread root status ID.
    public var conversationID: String?
    /// Post archive reads only: the status an own reply answers.
    public var replyTo: PostStatus?
    /// Post archive reads only: the own accounts' reposts of an own post,
    /// oldest first; empty for any other post.
    public var ownReposts: [PostOwnRepost]?
    enum CodingKeys: String, CodingKey {
        case id, source, accountHandle
        case accountURL = "accountUrl"
        case publishedAt, text, url, media
        case mediaURL = "mediaUrl"
        case mediaStatus, likes, reposts, replies, type, translations, sourceLanguage, quote, promoted,
            repostedBy, deletedOnX, kind
        case replyToStatusID = "replyToStatusId"
        case conversationID = "conversationId"
        case replyTo, ownReposts
    }
}
