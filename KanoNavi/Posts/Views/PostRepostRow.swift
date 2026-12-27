import SwiftUI

/// One reposted status as a compact row: a small portrait, the author and
/// the original time, two lines of wording, and its first image at the
/// trailing edge, which opens the viewer. At accessibility text sizes the
/// wording takes the row's width under the portrait and the image. Its
/// context menu opens, copies and shares the status.
struct PostRepostRow: View {
    let repost: PostRepostCard
    /// Opens the viewer over the status's images.
    let openImage: (PostGallery, PostImage) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showsOriginal = false

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top) {
                        avatar
                        Spacer(minLength: 8)
                        thumbnail
                    }
                    content
                }
            } else {
                HStack(alignment: .top, spacing: 10) {
                    avatar
                    content
                        .frame(maxWidth: .infinity, alignment: .leading)
                    thumbnail
                }
            }
        }
        .accessibilityElement(children: .contain)
        .postMenu(
            PostMenu(
                url: repost.status.url, isBilibili: false, text: repost.status.text,
                showsOriginal: showsOriginal),
            verticalMargin: 6)
    }

    private var avatar: some View {
        PostAvatarView(avatar: repost.status.avatar, diameter: 32)
    }

    private var thumbnail: some View {
        PostStatusThumbnails(gallery: repost.status.gallery, limit: 1, open: openImage)
    }

    @ViewBuilder private var content: some View {
        let status = repost.status
        VStack(alignment: .leading, spacing: 4) {
            if status.isUnavailable {
                Text(.Posts.statusUnavailable)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if repost.isDeletedOnX {
                    PostDeletedMark(label: .Posts.repostDeletedFromX)
                }
            } else {
                PostStatusHeader(
                    status: status, reference: repost.repostedAt, repostIsDeleted: repost.isDeletedOnX)
                if let text = status.text {
                    NowTitle(text: text, switchable: true, linksAddresses: true, original: $showsOriginal)
                        .font(.subheadline)
                        .lineLimit(2)
                }
            }
        }
    }
}
