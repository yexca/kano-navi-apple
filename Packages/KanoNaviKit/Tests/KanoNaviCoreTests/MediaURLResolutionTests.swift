import Foundation
import Testing

@testable import KanoNaviCore

/// The service writes its media root-relative (`/media/…`). They resolve
/// under the selected server's path, as API requests do, so a server behind
/// a path prefix keeps its images; a server without a path and absolute
/// addresses are unchanged.
struct MediaURLResolutionTests {
    /// A media address in a response, the server it came from, and where it
    /// is fetched.
    struct Case: Sendable, CustomTestStringConvertible {
        let server: String
        let value: String
        let expected: String

        var testDescription: String { "\(value) from \(server)" }
    }

    private static let prefixed = URL(string: "https://api.example.com/kano")!

    @Test(arguments: [
        Case(
            server: "https://example.com/kano", value: "/media/abc?v=1",
            expected: "https://example.com/kano/media/abc?v=1"),
        Case(
            server: "https://example.com/kano/", value: "/media/abc?v=1",
            expected: "https://example.com/kano/media/abc?v=1"),
        Case(
            server: "https://example.com/site/kano", value: "/assets/banner.png",
            expected: "https://example.com/site/kano/assets/banner.png"),
        Case(
            server: "https://example.com:8443/k%20n", value: "/media/journey/a.jpg",
            expected: "https://example.com:8443/k%20n/media/journey/a.jpg"),
        Case(
            server: "https://example.com", value: "/media/abc?v=1",
            expected: "https://example.com/media/abc?v=1"),
        Case(
            server: "https://example.com/", value: "/media/abc?v=1",
            expected: "https://example.com/media/abc?v=1"),
        Case(
            server: "https://example.com/kano", value: "https://cdn.example.org/media/abc?v=1",
            expected: "https://cdn.example.org/media/abc?v=1"),
        Case(
            server: "https://example.com", value: "https://cdn.example.org/media/abc?v=1",
            expected: "https://cdn.example.org/media/abc?v=1"),
    ])
    func mediaAddressResolvesUnderTheServer(_ item: Case) throws {
        let server = try #require(URL(string: item.server))
        let value = try #require(URL(string: item.value))

        #expect(resolveKanoMediaURL(value, against: server)?.absoluteString == item.expected)
    }

    @Test func accountAvatarsResolveUnderTheServerPath() throws {
        let avatars: [String: URL?] = [
            "x:kano_example": URL(string: "/media/account-avatar/x/kano_example?v=2"),
            "x:hidden_example": URL?.none,
            "x:remote_example": URL(string: "https://cdn.example.org/media/account-avatar/x/remote?v=1"),
        ]

        let map = resolveKanoAccountAvatars(avatars, against: Self.prefixed)

        #expect(
            map["x:kano_example"]??.absoluteString
                == "https://api.example.com/kano/media/account-avatar/x/kano_example?v=2")
        #expect(
            map["x:remote_example"]??.absoluteString
                == "https://cdn.example.org/media/account-avatar/x/remote?v=1")
        #expect(map["x:hidden_example"] == .some(nil))
    }

    @Test func clientResolvesAMediaAddressUnderItsPath() throws {
        let client = try APIClient(baseURL: Self.prefixed, transport: SequenceTransport([]))

        #expect(
            client.resolveMediaURL("/media/abc?v=1")?.absoluteString
                == "https://api.example.com/kano/media/abc?v=1")
        #expect(
            client.resolveMediaURL("https://cdn.example.org/media/abc")?.absoluteString
                == "https://cdn.example.org/media/abc")
    }

    @Test func dashboardMediaResolvesUnderTheServerPath() async throws {
        let url = try #require(Bundle.module.url(forResource: "dashboard", withExtension: "json"))
        var object = try #require(
            JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        object["accountAvatars"] = ["x:kano_example": "/media/account-avatar/x/kano_example?v=2"]
        let body = try JSONSerialization.data(withJSONObject: object)
        let transport = SequenceTransport([.success(TransportResponse(data: body, statusCode: 200))])
        let client = try APIClient(baseURL: Self.prefixed, transport: transport)

        let dashboard = try await client.dashboard()

        #expect(await transport.requests.first?.url?.path == "/kano/api/dashboard")
        #expect(dashboard.profile.avatarURL?.absoluteString == "https://api.example.com/kano/media/avatar")
        #expect(
            dashboard.videos.first?.thumbnailURL?.absoluteString
                == "https://api.example.com/kano/media/thumb")
        #expect(
            dashboard.accountAvatars["x:kano_example"]??.absoluteString
                == "https://api.example.com/kano/media/account-avatar/x/kano_example?v=2")
    }

    @Test func postsPageAvatarsResolveUnderTheServerPath() async throws {
        let page: [String: Any] = [
            "items": [], "adjacent": ["previous": NSNull(), "next": NSNull()], "total": 0, "page": 1,
            "hasNext": false, "revision": 1, "accountCounts": [:],
            "accountAvatars": ["x:kano_example": "/media/account-avatar/x/kano_example?v=2"],
        ]
        let body = try JSONSerialization.data(withJSONObject: page)
        let client = try APIClient(
            baseURL: Self.prefixed,
            transport: SequenceTransport([.success(TransportResponse(data: body, statusCode: 200))]))

        let map = try await client.posts(PostsRequest()).accountAvatars

        #expect(
            map["x:kano_example"]??.absoluteString
                == "https://api.example.com/kano/media/account-avatar/x/kano_example?v=2")
    }

    @Test func postVideoFilesResolveUnderTheServerPath() throws {
        let item = MediaItem(
            url: URL(string: "/media/still?v=1"), status: "ready", kind: .video,
            videoURL: URL(string: "/media/video?v=1"))
        let post = Post(
            id: "1", source: "x", publishedAt: .now, text: "",
            url: URL(string: "https://example.com/post/1")!,
            media: [item], mediaStatus: "ready",
            quote: PostQuote(
                url: URL(string: "https://example.com/post/2")!, unavailable: false, media: [item]))

        let resolved = post.resolvingMedia(against: Self.prefixed)

        #expect(
            resolved.media.first?.videoURL?.absoluteString == "https://api.example.com/kano/media/video?v=1")
        #expect(
            resolved.quote?.media.first?.videoURL?.absoluteString
                == "https://api.example.com/kano/media/video?v=1")
    }

    @Test func archiveMediaResolvesUnderTheServerPath() async throws {
        let client = try ArchiveFixtures.client(
            [
                "/kano/api/journey": "journey",
                "/kano/api/works": "works",
                "/kano/api/lineblog": "lineblog-index",
                "/kano/api/lineblog/posts/200": "lineblog-post",
            ],
            baseURL: Self.prefixed)

        let journey = try await client.journey()
        #expect(
            journey.branches.first?.portrait?.url.absoluteString
                == "https://api.example.com/kano/media/journey/portrait.jpg")

        let works = try await client.works()
        #expect(
            works.personal.first?.covers.first?.url.absoluteString
                == "https://api.example.com/kano/media/works/album.jpg")

        let index = try await client.lineBlog()
        #expect(
            index.posts.first?.thumbnail?.url.absoluteString
                == "https://api.example.com/kano/media/lineblog/thumb.jpg")

        let videos = try await client.lineBlogPost(id: "200").post.blocks.compactMap { block in
            if case .video(let video) = block { video } else { nil }
        }
        #expect(
            videos.first?.url.absoluteString == "https://api.example.com/kano/media/lineblog/clip.mp4")
    }

    @Test func worksUploadCoversResolveUnderTheServerPath() throws {
        let json = #"""
            {"updatedAt":"2026-11-07","revision":4,"uploads":{"2010-03-28-ddd444":{"cover":{"url":"/media/abc?v=1",
            "width":null,"height":null},"videos":[]}},
            "recent":[{"id":"BV3","source":"bilibili","title":"Other","url":"https://bili.example.com/video/BV3",
            "publishedAt":"2026-11-02T00:00:00Z","cover":{"url":"/media/def?v=2","width":96,"height":64},
            "origin":"operator","translations":null,"sourceLanguage":null,"alternates":[]}],
            "recentTotal":1}
            """#

        let uploads = try ArchiveFixtures.decode(WorksUploadsResponse.self, from: json)
            .resolvingMedia(against: Self.prefixed)

        #expect(
            uploads.uploads["2010-03-28-ddd444"]?.cover?.url.absoluteString
                == "https://api.example.com/kano/media/abc?v=1")
        #expect(
            uploads.recent.first?.cover?.url.absoluteString == "https://api.example.com/kano/media/def?v=2")
        #expect(uploads.recent.first?.url.absoluteString == "https://bili.example.com/video/BV3")
    }
}
