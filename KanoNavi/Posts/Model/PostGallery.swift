import Foundation

/// The images of one post or one quote, which the viewer pages through,
/// with the page they come from: where a video or GIF without the
/// service's copy plays, and the link under each image in the viewer.
struct PostGallery: Equatable {
    var images: [PostImage]
    /// The post or the quoted post on its platform, or `nil` when its
    /// address is not a web page.
    var url: URL?
    var isBilibili: Bool

    /// Whether `image` opens its post's page, where its video or GIF plays,
    /// rather than the viewer: a still without the service's copy, of a
    /// post that has a page. Every other image, a deleted post's still
    /// included, opens the viewer.
    func playsOnPage(_ image: PostImage) -> Bool {
        image.isStill && image.video == nil && url != nil
    }
}
