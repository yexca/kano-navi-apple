import Foundation
import KanoNaviCore

/// One ready image of a post or a quote, served by the Kano Navi service: a
/// photo, or the still of a video or GIF, which plays from the service's
/// copy once it holds one, else on X.
struct PostImage: Equatable, Identifiable {
    var id: String
    var url: URL
    var width: Int?
    var height: Int?
    var alt: String?
    var kind: MediaKind = .photo
    /// The service's copy of a video's or GIF's file; `nil` for a photo and
    /// until the copy is cached.
    var videoURL: URL?

    /// The ready media with a URL, in their order. Media still being cached
    /// or failed are left out.
    static func ready(_ media: [MediaItem]) -> [PostImage] {
        media.enumerated().compactMap { index, item in
            guard item.status == "ready", let url = item.url else { return nil }
            return PostImage(
                id: item.id ?? "\(index)-\(url.absoluteString)", url: url, width: item.width,
                height: item.height, alt: item.alt, kind: item.kind ?? .photo,
                videoURL: item.videoURL)
        }
    }

    /// A post's ready images: its `media`, or for a record with only the
    /// older single `mediaUrl`, that image when it is ready.
    static func ready(in post: Post) -> [PostImage] {
        if post.media.isEmpty == false {
            return ready(post.media)
        }
        guard post.mediaStatus == "ready", let url = post.mediaURL else { return [] }
        return [PostImage(id: url.absoluteString, url: url)]
    }

    /// Whether the image is the still of a video or GIF. An unknown kind
    /// shows as a photo.
    var isStill: Bool {
        kind == .video || kind == .gif
    }

    /// The video the viewer plays on this still's page: the service's copy,
    /// looping muted for a GIF. `nil` for a photo, and for a still whose
    /// copy is not cached, which plays on the post's page instead.
    var video: MediaVideo? {
        guard isStill, let videoURL else { return nil }
        return MediaVideo(url: videoURL, loops: kind == .gif)
    }

    /// The image's file, at its original size when known.
    var source: MediaImageSource {
        MediaImageSource(url: url, width: width, height: height)
    }

    /// Width over height, kept between tall and wide bounds so one image
    /// never takes the whole screen. `nil` when the size is unknown.
    var aspectRatio: CGFloat? {
        guard let width, let height, width > 0, height > 0 else { return nil }
        return min(max(CGFloat(width) / CGFloat(height), 0.75), 2)
    }
}
