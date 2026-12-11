import Foundation
import Testing

@testable import KanoNaviCore

/// A post archive page lists posts, replies with the status they answer, and
/// reposts with the reposted status, in one list.
struct PostArchiveItemTests {
    private static let prefixed = URL(string: "https://api.example.com/kano")!

    private static let page = #"""
        {"items":[
          {"kind":"repost","id":"repost-kano_example-30","accountHandle":"kano_example",
           "accountUrl":"https://example.com/kano_example","repostedAt":"2026-11-10T03:00:00Z","deletedOnX":true,
           "status":{"id":"30","authorHandle":"artist_example","authorName":"Artist",
             "authorAvatarUrl":"/media/account-avatar/x/artist_example?v=1","text":"Song out now",
             "publishedAt":"2026-11-09T12:00:00Z","url":"https://example.com/artist_example/status/30",
             "unavailable":false,"media":[{"status":"ready","url":"/media/s","kind":"video","videoUrl":"/media/v"}],
             "quote":{"url":"https://example.com/post/31","unavailable":false,"media":[{"status":"ready","url":"/media/q"}]}}},
          {"id":"20","source":"x","accountHandle":"kano_example","accountUrl":null,
           "publishedAt":"2026-11-10T02:00:00Z","text":"@friend_example thanks!","url":"https://example.com/post/20",
           "media":[],"mediaUrl":null,"mediaStatus":"none","kind":"reply","replyToStatusId":"19",
           "conversationId":"19","ownReposts":[],
           "replyTo":{"id":"19","authorHandle":"friend_example","authorName":null,"authorAvatarUrl":null,
             "text":"Hello","publishedAt":"2026-11-10T01:00:00Z","url":"https://example.com/post/19",
             "unavailable":false,"media":[{"status":"ready","url":"/media/r"}],"quote":null}},
          {"id":"10","source":"x","accountHandle":"kano_example","accountUrl":null,
           "publishedAt":"2026-11-09T02:00:00Z","text":"Morning","url":"https://example.com/post/10",
           "media":[],"mediaUrl":null,"mediaStatus":"none","kind":"post","replyToStatusId":null,
           "conversationId":null,"replyTo":null,
           "ownReposts":[{"accountHandle":"kano_sub","repostedAt":"2026-11-09T05:00:00Z","deletedOnX":true}]},
          {"id":"5","source":"x","accountHandle":"kano_example","accountUrl":null,
           "publishedAt":"2026-11-08T02:00:00Z","text":"Later kind","url":"https://example.com/post/5",
           "media":[],"mediaUrl":null,"mediaStatus":"none","kind":"thread"}
        ],
        "adjacent":{"previous":null,"next":null},"total":4,"page":1,"pageSize":50,"totalPages":1,
        "hasNext":false,"revision":7,"accountCounts":{"kano_example":4},"accountAvatars":{}}
        """#

    private func decoded() throws -> PostArchivePage {
        try JSONDecoder.kanoNavi().decode(PostArchivePage.self, from: Data(Self.page.utf8))
    }

    @Test func pageListsPostsRepliesAndRepostsInOrder() throws {
        let page = try decoded()

        #expect(page.items.map(\.id) == ["repost-kano_example-30", "20", "10", "5"])
        guard case .repost(let repost) = page.items[0] else {
            Issue.record("The first item is not a repost")
            return
        }
        #expect(repost.accountHandle == "kano_example")
        #expect(repost.deletedOnX == true)
        #expect(repost.status.authorName == "Artist")
        #expect(repost.status.quote?.url.absoluteString == "https://example.com/post/31")
        #expect(page.items[0].date == repost.repostedAt)
    }

    @Test func postsCarryTheirKindThreadAndReposts() throws {
        let posts = try decoded().items.compactMap(\.post)

        #expect(posts.map(\.kind) == [.reply, .post, .unknown("thread")])
        #expect(posts[0].replyToStatusID == "19")
        #expect(posts[0].conversationID == "19")
        #expect(posts[0].replyTo?.authorHandle == "friend_example")
        #expect(posts[0].replyTo?.unavailable == false)
        #expect(posts[1].replyTo == nil)
        #expect(
            posts[1].ownReposts == [
                PostOwnRepost(
                    accountHandle: "kano_sub",
                    repostedAt: try #require(posts[1].ownReposts?.first?.repostedAt),
                    deletedOnX: true)
            ])
        #expect(posts[2].ownReposts == nil)
    }

    /// The cache stores what it decoded; a repost keeps its kind through it.
    @Test func itemsSurviveEncodingAgain() throws {
        let page = try decoded()

        let data = try JSONEncoder.kanoNavi().encode(page)
        let again = try JSONDecoder.kanoNavi().decode(PostArchivePage.self, from: data)

        #expect(again == page)
    }

    @Test func repostAndReplyMediaResolveUnderTheServerPath() throws {
        let page = try decoded().resolvingMedia(against: Self.prefixed)

        guard case .repost(let repost) = page.items[0], case .post(let reply) = page.items[1] else {
            Issue.record("The items are not a repost and a reply")
            return
        }
        #expect(repost.status.media.first?.url?.absoluteString == "https://api.example.com/kano/media/s")
        #expect(repost.status.media.first?.videoURL?.absoluteString == "https://api.example.com/kano/media/v")
        #expect(
            repost.status.authorAvatarURL?.absoluteString
                == "https://api.example.com/kano/media/account-avatar/x/artist_example?v=1")
        #expect(
            repost.status.quote?.media.first?.url?.absoluteString == "https://api.example.com/kano/media/q")
        #expect(reply.replyTo?.media.first?.url?.absoluteString == "https://api.example.com/kano/media/r")
    }
}
