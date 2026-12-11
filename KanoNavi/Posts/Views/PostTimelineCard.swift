import SwiftUI

/// One block of the timeline on a card of its own, drawn as an inset
/// grouped list's section: the grouped cell background with rounded
/// corners, inset from the screen's edges. A block is a post, an own thread
/// or one account's reposts in a row.
struct PostTimelineCard: View {
    let block: PostTimelineBlock
    /// Opens the viewer over a post's, a quote's or a status's images.
    let openImage: (PostGallery, PostImage) -> Void

    var body: some View {
        Group {
            switch block {
            case .posts(let cards):
                PostThreadView(cards: cards, openImage: openImage)
            case .reposts(let reposts):
                PostRepostGroupView(reposts: reposts, openImage: openImage)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.groupedCellBackground, in: .rect(cornerRadius: 26))
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}
