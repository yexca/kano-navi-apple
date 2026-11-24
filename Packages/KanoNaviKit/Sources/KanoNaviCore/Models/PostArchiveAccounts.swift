import Foundation

/// The accounts the post archive filters by, from `/api/posts/months`: the
/// board's X accounts followed by the archive-only ones, and the Bilibili
/// mids of shown posts.
public struct PostArchiveAccounts: Codable, Equatable, Sendable {
    /// X handles, in the service's order.
    public var x: [String]
    /// Bilibili mids.
    public var bilibili: [String]

    public init(x: [String], bilibili: [String]) {
        self.x = x
        self.bilibili = bilibili
    }
}
