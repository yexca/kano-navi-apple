import Foundation
import KanoNaviCore

/// A stored X status shown with an archive item, as the timeline shows it:
/// the status an own reply answers, or a reposted one.
struct PostStatusCard: Equatable {
    /// The pool does not hold the status; only whom it is by and where it
    /// was are known.
    var isUnavailable: Bool
    /// X no longer has the status: it carries a Deleted mark and links
    /// nowhere on X.
    var isDeletedOnX: Bool
    /// The author's handle without `@`, or `nil` when unknown.
    var handle: String?
    /// The author's name to show: their name, else `@handle`; `nil` when
    /// neither is known.
    var authorName: String?
    /// The author's `@handle` beside a known name.
    var authorHandle: String?
    var avatar: PostAvatar
    var publishedAt: Date?
    var text: NowContentText?
    var images: [PostImage]
    /// The status on X, or `nil` when X no longer has it or its address is
    /// not a web page.
    var url: URL?

    init(status: PostStatus) {
        isUnavailable = status.unavailable
        isDeletedOnX = status.deletedOnX == true
        let handle = status.authorHandle.map { $0.hasPrefix("@") ? String($0.dropFirst()) : $0 }
            .flatMap { $0.isEmpty ? nil : $0 }
        self.handle = handle
        let name = status.authorName.flatMap { $0.isEmpty ? nil : $0 }
        authorName = name ?? handle.map { "@" + $0 }
        authorHandle = name != nil ? handle.map { "@" + $0 } : nil
        let letter = handle?.first { $0.isLetter || $0.isNumber }.map { String($0).uppercased() }
        avatar = status.authorAvatarURL.map(PostAvatar.image) ?? letter.map(PostAvatar.initial) ?? .symbol
        publishedAt = status.publishedAt
        text = status.text.flatMap { text in
            text.isEmpty
                ? nil
                : NowContentText(
                    text, sourceLanguage: status.sourceLanguage, translations: status.translations)
        }
        images = status.unavailable ? [] : PostImage.ready(status.media)
        url = isDeletedOnX ? nil : OutsideURL.web(status.url)
    }

    /// The status's images, for the viewer.
    var gallery: PostGallery {
        PostGallery(images: images, url: url, isBilibili: false)
    }
}
