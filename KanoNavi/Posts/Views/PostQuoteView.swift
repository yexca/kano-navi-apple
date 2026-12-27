import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The status a post quotes, nested in the post: its author, time, text in
/// the content language and images, with a button to open it when its
/// address is a web page and X still has it. An unavailable quote says so
/// and still links to where it was. Its context menu opens, copies and
/// shares the quoted status rather than the post.
struct PostQuoteView: View {
    let quote: PostQuoteCard
    /// Opens the viewer over the quote's images.
    let openImage: (PostGallery, PostImage) -> Void

    @Environment(\.openURL) private var openURL
    @State private var showsOriginal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if quote.isUnavailable {
                Label {
                    Text(.Posts.quoteUnavailable)
                } icon: {
                    Image(systemName: "text.bubble.badge.clock")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            } else {
                PostQuoteHeader(quote: quote)
                if let text = quote.text {
                    NowTitle(text: text, switchable: true, linksAddresses: true, original: $showsOriginal)
                        .font(.subheadline)
                }
                PostImageGrid(gallery: quote.gallery, limit: 2, maximumHeight: 180, open: openImage)
            }
            if let url = quote.url {
                Button {
                    openURL(url)
                } label: {
                    Label {
                        Text(quote.isBilibili ? .Posts.openQuoteBilibili : .Posts.openQuote)
                    } icon: {
                        Image(systemName: "arrow.up.right.square")
                    }
                }
                .buttonStyle(.compactLink)
                .font(.subheadline)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.fill.quaternary, in: .rect(cornerRadius: 12))
        // The card's own fill, which keeps the menu's preview opaque.
        .background(Color.groupedCellBackground, in: .rect(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.separator)
        }
        .contextMenu {
            PostMenu(
                url: quote.url, isBilibili: quote.isBilibili, text: quote.text, showsOriginal: showsOriginal)
        }
    }
}
