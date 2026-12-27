import KanoNaviCore
import SwiftUI

/// The status an own reply answers, above the reply: a small portrait, the
/// author and time, two lines of wording and small thumbnails. A status the
/// service does not hold is one line naming whom the reply answers. A
/// connector runs from it down to the reply's avatar. Its context menu
/// opens, copies and shares the status.
struct PostReplyParentView: View {
    let status: PostStatusCard
    /// The reply's time, which decides whether the status's names its year.
    let reference: Date
    /// Opens the viewer over the status's images.
    let openImage: (PostGallery, PostImage) -> Void

    /// The reply's avatar column, which the connector runs down the middle
    /// of (`PostAvatarView`'s diameter).
    @ScaledMetric(relativeTo: .subheadline) private var scaledColumn = 40

    @Environment(\.openURL) private var openURL
    @State private var showsOriginal = false

    private var column: CGFloat { min(scaledColumn, 64) }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 4) {
                if status.isUnavailable {
                    Circle()
                        .fill(.tertiary)
                        .frame(width: 8, height: 8)
                        .padding(.top, 6)
                } else {
                    PostAvatarView(avatar: status.avatar, diameter: 24)
                }
                Rectangle()
                    .fill(.separator)
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
            }
            .frame(width: column)
            .accessibilityHidden(true)

            if status.isUnavailable {
                missing
                    .padding(.bottom, 10)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    PostStatusHeader(status: status, reference: reference)
                    if let text = status.text {
                        NowTitle(text: text, switchable: true, linksAddresses: true, original: $showsOriginal)
                            .font(.subheadline)
                            .lineLimit(2)
                    }
                    PostStatusThumbnails(gallery: status.gallery, limit: 4, open: openImage)
                }
                .padding(.bottom, 10)
                .accessibilityElement(children: .contain)
                .postMenu(
                    PostMenu(
                        url: status.url, isBilibili: false, text: status.text, showsOriginal: showsOriginal),
                    verticalMargin: 6)
            }
        }
    }

    /// "Replying to @handle", linking to where the status was.
    @ViewBuilder private var missing: some View {
        let title: LocalizedStringResource =
            status.handle.map { .Posts.replyingTo("@" + $0) } ?? .Posts.replyingToPost
        if let url = status.url {
            Button {
                openURL(url)
            } label: {
                Text(title)
            }
            .buttonStyle(.compactLink)
            .font(.footnote)
        } else {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
