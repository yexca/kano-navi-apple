import SwiftUI

/// A post's ready images: one at its own shape, or up to four in a two-column
/// grid with the number of the rest on the last. An image opens the viewer
/// over the gallery's images, which plays a video or GIF the service holds;
/// one it does not hold opens the gallery's page.
///
/// The wide layout keeps several posts on screen: one image is no taller
/// than `maximumHeight`, at its own shape from the leading edge, and several
/// share one `PostImageMosaic` a little lower than that.
struct PostImageGrid: View {
    let gallery: PostGallery
    /// The most images drawn; the last drawn one counts the rest.
    var limit = 4
    /// The tallest the images get in the wide layout.
    var maximumHeight: CGFloat = 300
    /// Opens the viewer over the gallery's images on one of them.
    let open: (PostGallery, PostImage) -> Void

    @Environment(\.openURL) private var openURL
    @Environment(\.screenLayout) private var layout

    var body: some View {
        let images = gallery.images
        if images.count == 1, let image = images.first {
            let aspectRatio = image.aspectRatio ?? 16 / 9
            if layout == .wide {
                tile(image, aspectRatio: aspectRatio, hiddenCount: 0)
                    .frame(maxWidth: maximumHeight * aspectRatio)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                tile(image, aspectRatio: aspectRatio, hiddenCount: 0)
            }
        } else if images.isEmpty == false, layout == .wide {
            let shown = Array(images.prefix(limit))
            PostImageMosaic(
                images: shown, hiddenCount: images.count - shown.count,
                height: (maximumHeight * 0.8).rounded()
            ) { image, hiddenCount in
                tile(image, aspectRatio: nil, hiddenCount: hiddenCount)
            }
        } else if images.isEmpty == false {
            let shown = Array(images.prefix(limit))
            let rows = rows(of: shown)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) {
                ForEach(rows.indices, id: \.self) { index in
                    let row = rows[index]
                    GridRow {
                        ForEach(row) { image in
                            tile(
                                image, aspectRatio: 1,
                                hiddenCount: image.id == shown.last?.id ? images.count - shown.count : 0)
                        }
                        if row.count == 1 {
                            Color.clear
                                .gridCellUnsizedAxes([.horizontal, .vertical])
                        }
                    }
                }
            }
        }
    }

    private func tile(_ image: PostImage, aspectRatio: CGFloat?, hiddenCount: Int) -> PostImageTile {
        PostImageTile(
            image: image, aspectRatio: aspectRatio, hiddenCount: hiddenCount,
            playsOnPage: gallery.playsOnPage(image), open: { open(gallery, image) }, play: play)
    }

    private func play() {
        if let url = gallery.url {
            openURL(url)
        }
    }

    private func rows(of images: [PostImage]) -> [[PostImage]] {
        stride(from: 0, to: images.count, by: 2).map { Array(images[$0..<min($0 + 2, images.count)]) }
    }
}
