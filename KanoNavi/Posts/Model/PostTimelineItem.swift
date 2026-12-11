import Foundation

/// One item of the timeline as shown: a post, or an own account's repost.
enum PostTimelineItem: Equatable, Identifiable {
    case post(PostCard)
    case repost(PostRepostCard)

    var id: String {
        switch self {
        case .post(let card): card.id
        case .repost(let card): card.id
        }
    }

    /// When the item takes its place on the timeline: a post's publication,
    /// or the repost.
    var date: Date {
        switch self {
        case .post(let card): card.publishedAt
        case .repost(let card): card.repostedAt
        }
    }
}
