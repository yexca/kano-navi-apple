import Foundation
import KanoNaviCore

/// One item of a timeline page, a post or a repost, with the page's account
/// avatars, which its avatar resolves from.
nonisolated struct PostTimelineEntry: Equatable, Sendable {
    var item: PostArchiveItem
    /// The page's `accountAvatars`.
    var accountAvatars: [String: URL?]

    var id: String { item.id }
}
