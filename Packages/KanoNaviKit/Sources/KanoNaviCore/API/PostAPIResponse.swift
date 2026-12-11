import Foundation

extension Post: APIResponse {
    public func resolvingMedia(against baseURL: URL) -> Post {
        var value = self
        value.url = resolveKanoMediaURL(value.url, against: baseURL) ?? value.url
        value.accountURL = resolveKanoMediaURL(value.accountURL, against: baseURL)
        value.mediaURL = resolveKanoMediaURL(value.mediaURL, against: baseURL)
        value.media = value.media.map { $0.resolvingMedia(against: baseURL) }
        value.quote = value.quote?.resolvingMedia(against: baseURL)
        value.replyTo = value.replyTo?.resolvingMedia(against: baseURL)
        return value
    }
}

extension PostStatus {
    /// A copy with the status's, its avatar's and its quote's relative media
    /// URLs resolved against the API base URL.
    func resolvingMedia(against baseURL: URL) -> PostStatus {
        var value = self
        value.authorAvatarURL = resolveKanoMediaURL(value.authorAvatarURL, against: baseURL)
        value.media = value.media.map { $0.resolvingMedia(against: baseURL) }
        value.quote = value.quote?.resolvingMedia(against: baseURL)
        return value
    }
}

extension PostRepost {
    /// A copy with the reposted status's relative media URLs resolved
    /// against the API base URL.
    func resolvingMedia(against baseURL: URL) -> PostRepost {
        var value = self
        value.status = value.status.resolvingMedia(against: baseURL)
        return value
    }
}

extension PostQuote {
    /// A copy with the quoted post's relative media URLs resolved against the
    /// API base URL.
    func resolvingMedia(against baseURL: URL) -> PostQuote {
        var value = self
        value.media = value.media.map { $0.resolvingMedia(against: baseURL) }
        return value
    }
}
