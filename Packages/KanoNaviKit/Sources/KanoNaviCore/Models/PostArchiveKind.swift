import Foundation

/// What a post archive read lists: posts (the default), own replies to
/// other accounts, own accounts' reposts, or all of them in one order.
public enum PostArchiveKind: String, CaseIterable, Hashable, Sendable {
    case post
    case reply
    case repost
    case all
}
