import Foundation

/// `GET /api/posts/months`: the month index of one kind of the post
/// archive, with the accounts the archive filters by.
public struct PostsMonthsRequest: APIRequest {
    public typealias Response = PostMonthsResponse
    public let path = "/api/posts/months"
    /// What the archive lists; `post`, the default, sends no `kind`.
    public let kind: PostArchiveKind
    public var queryItems: [URLQueryItem] {
        kind == .post ? [] : [URLQueryItem(name: "kind", value: kind.rawValue)]
    }
    public init(kind: PostArchiveKind = .post) {
        self.kind = kind
    }
    public func validate() throws {}
}
