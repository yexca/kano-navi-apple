import Foundation

/// A stored X status shown with a post archive item: the status an own
/// reply answers, or a reposted one. An unavailable status carries only its
/// `id`, `authorHandle` and `url`.
public struct PostStatus: Codable, Equatable, Sendable {
    public var id: String?
    public var authorHandle: String?
    public var authorName: String?
    /// The author's avatar as `accountAvatars` gives it, or `nil`.
    public var authorAvatarURL: URL?
    public var text: String?
    public var publishedAt: Date?
    public var url: URL
    public var unavailable: Bool
    /// `true` when X no longer has the status; missing for every other one.
    public var deletedOnX: Bool?
    public var media: [MediaItem]
    public var translations: Translations?
    public var sourceLanguage: String?
    /// The status a reposted status quotes; always `nil` on a reply's
    /// parent.
    public var quote: PostQuote?

    public init(
        id: String? = nil, authorHandle: String? = nil, authorName: String? = nil,
        authorAvatarURL: URL? = nil,
        text: String? = nil, publishedAt: Date? = nil, url: URL, unavailable: Bool = false,
        deletedOnX: Bool? = nil, media: [MediaItem] = [], translations: Translations? = nil,
        sourceLanguage: String? = nil, quote: PostQuote? = nil
    ) {
        self.id = id
        self.authorHandle = authorHandle
        self.authorName = authorName
        self.authorAvatarURL = authorAvatarURL
        self.text = text
        self.publishedAt = publishedAt
        self.url = url
        self.unavailable = unavailable
        self.deletedOnX = deletedOnX
        self.media = media
        self.translations = translations
        self.sourceLanguage = sourceLanguage
        self.quote = quote
    }

    enum CodingKeys: String, CodingKey {
        case id, authorHandle, authorName
        case authorAvatarURL = "authorAvatarUrl"
        case text, publishedAt, url, unavailable, deletedOnX, media, translations, sourceLanguage, quote
    }
}
