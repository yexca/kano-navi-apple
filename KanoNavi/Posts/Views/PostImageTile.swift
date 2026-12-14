import KanoNaviCore
import SwiftUI

/// One image of a post, cropped to fill a tile of the given shape, or the
/// whole frame it is given when it has no shape of its own. A photo
/// opens the viewer; a video's or GIF's still carries its mark and opens the
/// viewer, which plays the service's copy, or without one the post on X,
/// where it plays. The tile counting the images not drawn opens the viewer
/// whatever it shows, since the viewer reaches them.
struct PostImageTile: View {
    let image: PostImage
    /// The tile's width over its height, or `nil` to fill the frame it is
    /// given, as a tile of `PostImageMosaic` does.
    let aspectRatio: CGFloat?
    /// Images not drawn after this one, shown as `+N` over it.
    let hiddenCount: Int
    /// Whether the image opens its post's page, where its video or GIF
    /// plays, rather than the viewer (`PostGallery/playsOnPage(_:)`).
    let playsOnPage: Bool
    /// Opens the viewer on this image.
    let open: () -> Void
    /// Opens the post where its video or GIF plays.
    let play: () -> Void

    private var plays: Bool { playsOnPage && hiddenCount == 0 }

    var body: some View {
        Button(action: plays ? play : open) {
            surface
                .overlay {
                    MediaImage(decorative: image.source, contentMode: .fill)
                }
                .overlay {
                    if hiddenCount > 0 {
                        Text(.Posts.moreImages(hiddenCount))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(.black.opacity(0.45))
                    } else {
                        PostMediaKindMark(kind: image.kind)
                    }
                }
                .clipShape(.rect(cornerRadius: 8))
                .contentShape(.rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        // Keep the height the width gives; a List row placing the row
        // at its measured height must not squeeze the image narrower.
        .fixedSize(horizontal: false, vertical: aspectRatio != nil)
        .accessibilityLabel(Self.label(of: image))
        .accessibilityAddTraits(.isImage)
        .accessibilityHint(Text(hint))
    }

    /// The empty tile under the image: of the tile's shape, or as large as
    /// the frame it is given.
    @ViewBuilder private var surface: some View {
        if let aspectRatio {
            Rectangle()
                .fill(.fill.tertiary)
                .aspectRatio(aspectRatio, contentMode: .fit)
        } else {
            Rectangle()
                .fill(.fill.tertiary)
        }
    }

    /// What VoiceOver reads for an image, here and in the viewer: its
    /// description, after "Video" or "GIF" for a still; without one, what
    /// it is.
    static func label(of image: PostImage) -> Text {
        let kind = PostMediaKindMark.name(of: image.kind)
        if let alt = image.alt, alt.isEmpty == false {
            if let kind {
                return Text(.Posts.mediaWithDescription(String(localized: kind), alt))
            }
            return Text(verbatim: alt)
        }
        return Text(kind ?? .Posts.image)
    }

    private var hint: LocalizedStringResource {
        if plays {
            return image.kind == .gif ? .Posts.playGif : .Posts.playVideo
        }
        if hiddenCount == 0, let video = image.video {
            return video.loops ? .Posts.playGifHint : .Posts.playVideoHint
        }
        return .Posts.openImageHint
    }
}
