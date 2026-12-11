import SwiftUI

/// A post, or an own thread oldest post first. A reply opens with the
/// status it answers; a thread's later posts show only their time, set in
/// under the first post's avatar on a connector.
struct PostThreadView: View {
    let cards: [PostCard]
    /// Opens the viewer over a post's, a quote's or a status's images.
    let openImage: (PostGallery, PostImage) -> Void

    /// The avatar column the connector runs down (`PostAvatarView`'s
    /// diameter).
    @ScaledMetric(relativeTo: .subheadline) private var scaledColumn = 40

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// At accessibility sizes the later posts keep their width, set in only
    /// by the connector.
    private var column: CGFloat { dynamicTypeSize.isAccessibilitySize ? 12 : min(scaledColumn, 64) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(cards.indices, id: \.self) { index in
                let card = cards[index]
                if index == 0 {
                    if let parent = card.replyTo {
                        PostReplyParentView(status: parent, reference: card.publishedAt, openImage: openImage)
                            .padding(.top, 12)
                    }
                    PostCardView(card: card, openImage: openImage)
                } else {
                    HStack(alignment: .top, spacing: 10) {
                        Rectangle()
                            .fill(.separator)
                            .frame(width: 2)
                            .frame(maxHeight: .infinity)
                            .frame(width: column)
                            .accessibilityHidden(true)
                        PostCardView(card: card, threadStart: cards[0].publishedAt, openImage: openImage)
                    }
                }
            }
        }
    }
}
