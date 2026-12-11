import SwiftUI

/// A shown status's first images as small square tiles in a row, each
/// opening the viewer over the status's images.
struct PostStatusThumbnails: View {
    let gallery: PostGallery
    /// The most tiles drawn; the viewer reaches the rest.
    let limit: Int
    /// Opens the viewer over the status's images on one of them.
    let open: (PostGallery, PostImage) -> Void

    @ScaledMetric(relativeTo: .footnote) private var side = 52

    @Environment(\.openURL) private var openURL

    var body: some View {
        let shown = Array(gallery.images.prefix(limit))
        if shown.isEmpty == false {
            HStack(spacing: 4) {
                ForEach(shown) { image in
                    PostImageTile(
                        image: image, aspectRatio: 1,
                        hiddenCount: image.id == shown.last?.id ? gallery.images.count - shown.count : 0,
                        playsOnPage: gallery.playsOnPage(image), open: { open(gallery, image) },
                        play: play
                    )
                    .frame(width: min(side, 88))
                }
            }
        }
    }

    private func play() {
        if let url = gallery.url {
            openURL(url)
        }
    }
}
