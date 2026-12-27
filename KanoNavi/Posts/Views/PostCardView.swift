import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One post: for a repost, the accounts of Kano's that reposted it; its
/// header with the avatar, who wrote it and when, and the button that opens
/// the original, or for a later post of an own thread only its time; then
/// its text in the content language, its images, the post it quotes and the
/// own accounts' reposts of it. Its context menu opens, copies and shares it.
struct PostCardView: View {
    let card: PostCard
    /// When the thread this post continues began, or `nil` for a post that
    /// opens its block.
    var threadStart: Date?
    /// Opens the viewer over the post's or the quote's images.
    let openImage: (PostGallery, PostImage) -> Void

    @State private var showsOriginal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if case .reposted(let accounts) = card.mark {
                PostRepostLabel(accounts: accounts)
            }
            if let threadStart {
                PostThreadFollowHeader(card: card, threadStart: threadStart)
            } else {
                PostHeader(card: card)
            }
            if let text = card.text {
                NowTitle(text: text, switchable: true, linksAddresses: true, original: $showsOriginal)
            }
            PostImageGrid(gallery: card.gallery, open: openImage)
            if let quote = card.quote {
                PostQuoteView(quote: quote, openImage: openImage)
            }
            PostOwnRepostsView(lines: card.ownReposts, reference: card.publishedAt)
        }
        .padding(.vertical, 6)
        // Take the height the content needs; a List row placed at a smaller
        // height would squeeze wrapped text to one truncated line.
        .fixedSize(horizontal: false, vertical: true)
        .postMenu(
            PostMenu(
                url: card.url, isBilibili: card.isBilibili, text: card.text, showsOriginal: showsOriginal))
    }
}
