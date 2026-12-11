import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// What the viewer shows under a post image: its description when it has
/// one, and the button that opens the post, which for a video's or GIF's
/// still without the service's copy plays it on X. A post without a web
/// address, or one X no longer has, has no button.
struct PostImageCaption: View {
    let image: PostImage
    let gallery: PostGallery

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let alt = image.alt, alt.isEmpty == false {
                Text(verbatim: alt)
                    .font(.subheadline)
            }
            if let url = gallery.url {
                Button {
                    openURL(url)
                } label: {
                    Label {
                        Text(title)
                    } icon: {
                        icon
                    }
                }
                .buttonStyle(.compactLink)
                .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var title: LocalizedStringResource {
        guard gallery.playsOnPage(image) else { return .Posts.openPost }
        return image.kind == .gif ? .Posts.playGif : .Posts.playVideo
    }

    @ViewBuilder
    private var icon: some View {
        if gallery.playsOnPage(image) {
            Image(systemName: "play.fill")
        } else if gallery.isBilibili {
            PlatformLogo.bilibili.image
        } else {
            PlatformLogo.x.image
        }
    }
}
