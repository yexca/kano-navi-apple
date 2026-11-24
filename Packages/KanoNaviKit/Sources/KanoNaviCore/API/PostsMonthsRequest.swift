import Foundation

public struct PostsMonthsRequest: APIRequest {
    public typealias Response = PostMonthsResponse
    public let path = "/api/posts/months"
    public let queryItems: [URLQueryItem] = []
    public init() {}
    public func validate() throws {}
}
