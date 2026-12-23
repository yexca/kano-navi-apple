import KanoNaviCore
import SwiftUI

/// An article's newest comments under it, each on a card, and the way to all
/// of them when there are more.
struct LineBlogCommentsPreview: View {
    let articleID: String
    /// Newest first.
    let comments: [LineBlogComment]

    /// How many comments show under the article.
    private static let limit = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(.LineBlog.commentCount(comments.count))
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 2)

            ForEach(comments.prefix(Self.limit)) { comment in
                LineBlogCommentRow(comment: comment)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.fill.quaternary, in: .rect(cornerRadius: 12))
            }

            if comments.count > Self.limit {
                NavigationLink(value: LineBlogDestination.comments(articleID: articleID)) {
                    Text(.LineBlog.commentsSeeAll)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.tint)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 14)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(.fill.quaternary, in: .rect(cornerRadius: 12))
                        .contentShape(.rect(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("lineblog.comments.all")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
