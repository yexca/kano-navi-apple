import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// A shown status's author, its time (with the year when it is not the
/// reference's), the Deleted mark, and the X button when X still has it.
struct PostStatusHeader: View {
    let status: PostStatusCard
    /// The time of the post or repost the status is shown with.
    let reference: Date
    /// Whether to show the Deleted mark for the repost itself, when X still
    /// has the status.
    var repostIsDeleted = false

    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            FlowLayout(spacing: 6) {
                if let name = status.authorName {
                    Text(verbatim: name)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                }
                if let handle = status.authorHandle {
                    Text(verbatim: handle)
                }
                if let publishedAt = status.publishedAt {
                    Text(verbatim: JSTTimeFormat.dateTime(publishedAt, besides: reference, locale: locale))
                        .monospacedDigit()
                }
                if status.isDeletedOnX {
                    PostDeletedMark()
                } else if repostIsDeleted {
                    PostDeletedMark(label: .Posts.repostDeletedFromX)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let url = status.url {
                Button {
                    openURL(url)
                } label: {
                    Label {
                        Text(.Posts.sourceX)
                    } icon: {
                        PlatformLogo.x.image
                    }
                    .labelStyle(.iconOnly)
                }
                .buttonStyle(.postOpen)
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
}
