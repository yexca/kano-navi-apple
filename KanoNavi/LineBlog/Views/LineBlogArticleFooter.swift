import KanoNaviCore
import SwiftUI

/// The end of an article: its newest archived comments, the older and the
/// newer article, and where the article was recovered from.
struct LineBlogArticleFooter: View {
    let response: LineBlogPostResponse
    /// The article's comments, newest first, or `nil` while they have not
    /// been read.
    let comments: [LineBlogComment]?
    let display: LineBlogTranslationDisplay
    /// The archive's article list; empty when it has not been read.
    let summaries: [LineBlogPostSummary]
    /// Replaces the article on screen with a neighbour.
    let show: (String) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Divider()

            if let comments, comments.isEmpty == false {
                LineBlogCommentsPreview(articleID: response.post.id, comments: comments)
            } else {
                // The article states its own count; a copy cached before the
                // service counted them takes it from the article list.
                LineBlogCommentsLink(
                    articleID: response.post.id,
                    count: response.post.commentCount ?? summary(response.post.id)?.commentCount)
            }

            if response.previousID != nil || response.nextID != nil {
                let layout =
                    dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
                layout {
                    // `previousID` is the older article, `nextID` the newer.
                    if let id = response.previousID {
                        LineBlogNeighborButton(direction: .older, summary: summary(id), display: display) {
                            show(id)
                        }
                    }
                    if let id = response.nextID {
                        LineBlogNeighborButton(direction: .newer, summary: summary(id), display: display) {
                            show(id)
                        }
                    }
                }
                // Both cards take the height of the taller one.
                .fixedSize(horizontal: false, vertical: true)
            }

            LineBlogSourceLinks(
                original: OutsideURL.web(response.post.url),
                capture: OutsideURL.web(response.post.archiveURL))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func summary(_ id: String) -> LineBlogPostSummary? {
        summaries.first { $0.id == id }
    }
}
