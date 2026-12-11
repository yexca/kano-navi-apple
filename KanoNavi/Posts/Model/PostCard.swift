import Foundation
import KanoNaviCore

/// One post as the Posts tab shows it, from the dashboard or an archive page.
/// A reply's wording leaves out the @handles it opens with, since the status
/// it answers shows above it; a post of an own thread leaves out only those
/// of its own account, which X adds to a reply to oneself.
struct PostCard: Equatable, Identifiable {
    var id: String
    var account: PostAccount
    var avatar: PostAvatar
    /// Why the board shows another account's post, or `nil` for Kano's own.
    var mark: PostMark?
    var publishedAt: Date
    /// The text, or `nil` when the post has none (a Bilibili dynamic of
    /// emoji only, or a bare forward).
    var text: NowContentText?
    var images: [PostImage]
    var quote: PostQuoteCard?
    /// The original post on X or Bilibili, or `nil` when its address is not
    /// a web page or X no longer has it.
    var url: URL?
    /// X no longer has the post: it shows a Deleted mark in place of its X
    /// button and links nowhere on X.
    var isDeletedOnX: Bool
    /// A related account's post promoted onto the board.
    var isPromoted: Bool
    /// The own X post this one answers, which links the posts of an own
    /// thread.
    var replyToStatusID: String?
    /// The status an own reply to another account answers, shown above it.
    var replyTo: PostStatusCard?
    /// The own accounts' reposts of the post, oldest first.
    var ownReposts: [PostOwnRepostLine]

    /// - Parameters:
    ///   - accountAvatars: The snapshot's or archive page's account avatars.
    ///   - profileAvatarURL: Kano's profile avatar, for Kano's own posts without
    ///     an account avatar.
    init(post: Post, accountAvatars: [String: URL?]?, profileAvatarURL: URL?) {
        id = post.id
        account = PostAccount(source: post.source, handle: post.accountHandle)
        avatar = PostAvatar(post: post, accountAvatars: accountAvatars, profileAvatarURL: profileAvatarURL)
        mark = PostMark(post: post)
        publishedAt = post.publishedAt
        let isReply = post.kind == .reply
        // A reply drops every opening mention; an own thread post only its
        // own account's.
        let only: String? =
            switch account {
            case .x(let handle): handle
            default: nil
            }
        let trims = post.source == "x" && (isReply || (post.replyToStatusID != nil && only != nil))
        let wording = trims ? PostMentions.strippingLeading(post.text, only: isReply ? nil : only) : post.text
        let translations =
            trims
            ? PostMentions.strippingLeading(post.translations, only: isReply ? nil : only) : post.translations
        text =
            wording.isEmpty
            ? nil
            : NowContentText(wording, sourceLanguage: post.sourceLanguage, translations: translations)
        images = PostImage.ready(in: post)
        quote = post.quote.map { PostQuoteCard(quote: $0, isBilibili: post.source == "bilibili") }
        isDeletedOnX = post.deletedOnX == true
        url = isDeletedOnX ? nil : OutsideURL.web(post.url)
        isPromoted = post.promoted == true
        replyToStatusID = post.replyToStatusID
        replyTo = isReply ? post.replyTo.map(PostStatusCard.init(status:)) : nil
        ownReposts = (post.ownReposts ?? []).map(PostOwnRepostLine.init(repost:))
    }

    var isBilibili: Bool { account == .bilibili }

    /// The post's own images, for the viewer.
    var gallery: PostGallery {
        PostGallery(images: images, url: url, isBilibili: isBilibili)
    }
}
