import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct PostCardTests {
    @Test func xPostIsNamedByItsHandle() throws {
        let card = try PostFixtures.card(PostFixtures.json(id: "1", handle: "kano_example"))

        #expect(card.account == .x(handle: "kano_example"))
        #expect(card.isBilibili == false)
        #expect(card.mark == nil)
    }

    @Test func bilibiliDynamicIsNamedByItsPlatform() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(id: "bilibili-1", source: "bilibili", handle: "316381099"))

        #expect(card.account == .bilibili)
        #expect(card.isBilibili)
    }

    @Test(arguments: [nil, []] as [[String]?])
    func promotedPostIsTheAgencys(_ repostedBy: [String]?) throws {
        let card = try PostFixtures.card(
            PostFixtures.json(id: "1", handle: "agency", promoted: true, repostedBy: repostedBy))

        #expect(card.mark == .agency)
    }

    /// A promoted post that names the accounts that reposted it is a repost,
    /// marked with those accounts, not the agency's post.
    @Test func repostedPostNamesTheAccountsThatRepostedIt() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1", handle: "artist_example", promoted: true, repostedBy: ["kano_example", "@kano_sub"]))

        #expect(card.account == .x(handle: "artist_example"))
        #expect(card.mark == .reposted(by: ["kano_example", "kano_sub"]))
    }

    @Test func repostingAccountsReadAsOneListInTheLocalesForm() {
        let accounts = ["kano_example", "kano_sub"]

        #expect(PostMark.accountList(["kano_example"], locale: Locale(identifier: "en")) == "@kano_example")
        #expect(
            PostMark.accountList(accounts, locale: Locale(identifier: "en")) == "@kano_example and @kano_sub")
        #expect(
            PostMark.accountList(accounts, locale: Locale(identifier: "zh-Hans")) == "@kano_example和@kano_sub"
        )
    }

    @Test func emptyTextIsLeftOut() throws {
        let card = try PostFixtures.card(PostFixtures.json(id: "1", source: "bilibili", text: ""))

        #expect(card.text == nil)
    }

    @Test func onlyReadyMediaAreShown() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1",
                media: [
                    PostFixtures.media("a"), PostFixtures.media("b", status: "pending"),
                    PostFixtures.media("c", status: "failed"), PostFixtures.media("d"),
                ]))

        #expect(card.images.map(\.id) == ["a", "d"])
        #expect(card.images.first?.aspectRatio == 1.5)
    }

    @Test func mediaKeepTheirKindAndAPhotoIsTheDefault() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1",
                media: [
                    PostFixtures.media("v", kind: "video"), PostFixtures.media("g", kind: "gif"),
                    PostFixtures.media("p", kind: "photo"), PostFixtures.media("none"),
                    PostFixtures.media("new", kind: "sticker"),
                ]))

        #expect(card.images.map(\.kind) == [.video, .gif, .photo, .photo, .unknown("sticker")])
        #expect(card.images.map(\.isStill) == [true, true, false, false, false])
    }

    /// A video's or GIF's still with the service's copy plays it in the
    /// viewer, a GIF looping muted; without one it plays on X.
    @Test func stillsPlayTheServicesCopyElseThePostOnX() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1",
                media: [
                    PostFixtures.media("v", kind: "video", videoURL: "https://example.com/media/v.mp4"),
                    PostFixtures.media("g", kind: "gif", videoURL: "https://example.com/media/g.mp4"),
                    PostFixtures.media("x", kind: "video"),
                    PostFixtures.media("p", kind: "photo", videoURL: "https://example.com/media/p.mp4"),
                ]))

        let video = try #require(URL(string: "https://example.com/media/v.mp4"))
        let gif = try #require(URL(string: "https://example.com/media/g.mp4"))
        #expect(
            card.images.map(\.video) == [
                MediaVideo(url: video, loops: false), MediaVideo(url: gif, loops: true), nil, nil,
            ])
        #expect(card.images.map { card.gallery.playsOnPage($0) } == [false, false, true, false])
    }

    /// A post X no longer has links nowhere on X, so a still without the
    /// service's copy opens the viewer; its quote keeps its own link.
    @Test func postDeletedOnXLinksNowhereOnX() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1", media: [PostFixtures.media("x", kind: "video")], quote: PostFixtures.quote(),
                deletedOnX: true))

        #expect(card.isDeletedOnX)
        #expect(card.url == nil)
        let still = try #require(card.images.first)
        #expect(card.gallery.playsOnPage(still) == false)
        #expect(card.quote?.url?.absoluteString == "https://example.com/post/Q1")
    }

    /// A quote of a status X no longer has links nowhere on X: its video
    /// still without the service's copy opens the viewer.
    @Test func quoteDeletedOnXLinksNowhereOnX() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1",
                quote: PostFixtures.quote(media: [PostFixtures.media("q", kind: "video")], deletedOnX: true)))

        let quote = try #require(card.quote)
        #expect(quote.isDeletedOnX)
        #expect(quote.url == nil)
        let still = try #require(quote.images.first)
        #expect(quote.gallery.playsOnPage(still) == false)
        #expect(card.url?.absoluteString == "https://example.com/post/1")
    }

    @Test func postWithoutTheMarkIsOnX() throws {
        let card = try PostFixtures.card(PostFixtures.json(id: "1", quote: PostFixtures.quote()))

        #expect(card.isDeletedOnX == false)
        #expect(card.url?.absoluteString == "https://example.com/post/1")
        #expect(card.quote?.isDeletedOnX == false)
    }

    @Test func galleriesLinkThePostAndTheQuote() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1", media: [PostFixtures.media("a")],
                quote: PostFixtures.quote(media: [PostFixtures.media("q", kind: "video")])))

        #expect(card.gallery.images.map(\.id) == ["a"])
        #expect(card.gallery.url?.absoluteString == "https://example.com/post/1")
        #expect(card.gallery.isBilibili == false)
        let quote = try #require(card.quote)
        #expect(quote.gallery.images.map(\.id) == ["q"])
        #expect(quote.gallery.url?.absoluteString == "https://example.com/post/Q1")
    }

    /// A server could name another app's scheme as a post's address; such a
    /// post and quote keep their content but offer nothing to open.
    @Test func addressThatIsNotAWebPageIsNotOpened() throws {
        var json = PostFixtures.json(id: "1", media: [PostFixtures.media("a")])
        json["url"] = "tel:0000"
        var quote = PostFixtures.quote()
        quote["url"] = "kanonavi://schedule"
        json["quote"] = quote

        let card = try PostFixtures.card(json)

        #expect(card.url == nil)
        #expect(card.gallery.url == nil)
        #expect(card.images.map(\.id) == ["a"])
        #expect(card.quote?.url == nil)
        #expect(card.quote?.gallery.url == nil)
    }

    @Test func olderSingleMediaURLIsShownWhenReady() throws {
        let ready = try PostFixtures.card(
            PostFixtures.json(id: "1", mediaURL: "https://example.com/media/one", mediaStatus: "ready"))
        let pending = try PostFixtures.card(
            PostFixtures.json(id: "2", mediaURL: "https://example.com/media/two", mediaStatus: "pending"))

        #expect(ready.images.map(\.url.absoluteString) == ["https://example.com/media/one"])
        #expect(pending.images.isEmpty)
    }

    @Test func quoteShowsItsAuthorTextAndReadyImages() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1",
                quote: PostFixtures.quote(
                    name: "Quoted Name",
                    media: [PostFixtures.media("q1"), PostFixtures.media("q2", status: "pending")])))

        let quote = try #require(card.quote)
        #expect(quote.isUnavailable == false)
        #expect(quote.authorName == "Quoted Name")
        #expect(quote.authorHandle == "@quoted")
        #expect(quote.text?.original == "Quoted")
        #expect(quote.images.map(\.id) == ["q1"])
    }

    @Test func quoteWithoutANameShowsItsHandle() throws {
        let card = try PostFixtures.card(PostFixtures.json(id: "1", quote: PostFixtures.quote()))

        #expect(card.quote?.authorName == "@quoted")
        #expect(card.quote?.authorHandle == nil)
    }

    @Test func unavailableQuoteKeepsOnlyItsLink() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "1",
                quote: PostFixtures.quote(
                    unavailable: true, handle: nil, text: nil, media: [PostFixtures.media("q")])))

        let quote = try #require(card.quote)
        #expect(quote.isUnavailable)
        #expect(quote.text == nil)
        #expect(quote.images.isEmpty)
        #expect(quote.url?.absoluteString == "https://example.com/post/Q1")
    }

    @Test func forwardedDynamicsAuthorIsNeverNamedByMid() throws {
        let card = try PostFixtures.card(
            PostFixtures.json(
                id: "bilibili-1", source: "bilibili", quote: PostFixtures.quote(handle: "12345")))

        #expect(card.quote?.isBilibili == true)
        #expect(card.quote?.authorName == nil)
        #expect(card.quote?.authorHandle == nil)
    }
}
