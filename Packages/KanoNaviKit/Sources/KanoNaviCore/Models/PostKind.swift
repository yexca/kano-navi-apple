import Foundation

/// What a post archive item that is a post is: an own reply to another
/// account, or any other post. A code the service adds later decodes as
/// `unknown`.
public enum PostKind: UnknownCode, Hashable {
    case post
    case reply
    case unknown(String)

    public static let knownValues: [String: PostKind] = [
        "post": .post,
        "reply": .reply,
    ]

    public static func unknownValue(_ rawValue: String) -> PostKind {
        .unknown(rawValue)
    }

    public var rawValue: String {
        switch self {
        case .post: "post"
        case .reply: "reply"
        case .unknown(let value): value
        }
    }
}
