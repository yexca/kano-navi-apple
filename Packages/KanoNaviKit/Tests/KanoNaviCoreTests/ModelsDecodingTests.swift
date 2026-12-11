import Foundation
import Testing

@testable import KanoNaviCore

struct ModelsDecodingTests {
    private func fixture(_ name: String) throws -> Data {
        let filename = name + ".json"
        let candidates = [
            Bundle.module.url(forResource: name, withExtension: "json"),
            Bundle.module.bundleURL.appendingPathComponent(filename),
            Bundle.module.bundleURL
                .appendingPathComponent("KanoNaviKit_KanoNaviCoreTests.bundle")
                .appendingPathComponent(filename),
            Bundle.module.bundleURL
                .appendingPathComponent("Contents/Resources/KanoNaviKit_KanoNaviCoreTests.bundle")
                .appendingPathComponent(filename),
        ].compactMap { $0 }
        let url = try #require(candidates.first { FileManager.default.fileExists(atPath: $0.path) })
        return try Data(contentsOf: url)
    }

    @Test func decodesEveryEndpointFixture() throws {
        let decoder = JSONDecoder.kanoNavi()
        _ = try decoder.decode(Dashboard.self, from: fixture("dashboard"))
        _ = try decoder.decode(CalendarPage.self, from: fixture("calendar-page-1"))
        _ = try decoder.decode(CalendarPage.self, from: fixture("calendar-page-2"))
        _ = try decoder.decode(PostArchivePage.self, from: fixture("posts-page"))
        _ = try decoder.decode(VideoArchivePage.self, from: fixture("videos-page"))
        _ = try decoder.decode(PostMonthsResponse.self, from: fixture("post-months"))
        _ = try decoder.decode(ArchiveMonthsResponse.self, from: fixture("video-months"))
        _ = try decoder.decode(WorksUploadsResponse.self, from: fixture("works-uploads"))
        _ = try decoder.decode(HealthResponse.self, from: fixture("health"))
        _ = try decoder.decode(RevisionResponse.self, from: fixture("revision"))
    }

    /// The contract's optional links: blank, not a URL, or a web address
    /// without a host each decode as absent, and the record around them and
    /// the rest of the response still decode.
    @Test func anUnusableOptionalLinkDecodesAsAbsent() throws {
        var object = try #require(
            JSONSerialization.jsonObject(with: fixture("dashboard")) as? [String: Any])
        var profile = try #require(object["profile"] as? [String: Any])
        profile["bannerUrl"] = ""
        object["profile"] = profile
        var event = try #require((object["events"] as? [[String: Any]])?.first)
        event["url"] = ""
        var link = try #require((event["links"] as? [[String: Any]])?.first)
        link["url"] = "https://example.com bad"
        event["links"] = [link]
        object["events"] = [event]
        var post = try #require((object["posts"] as? [[String: Any]])?.first)
        post["accountUrl"] = "  "
        object["posts"] = [post]
        var video = try #require((object["videos"] as? [[String: Any]])?.first)
        video["thumbnailUrl"] = "https://"
        object["videos"] = [video]
        object["accountAvatars"] = ["x:hidden": NSNull(), "x:blank": "", "x:kept": "/media/avatar"]

        let dashboard = try JSONDecoder.kanoNavi().decode(
            Dashboard.self, from: JSONSerialization.data(withJSONObject: object))

        #expect(dashboard.profile.bannerURL == nil)
        #expect(dashboard.profile.avatarURL != nil)
        let decodedEvent = try #require(dashboard.events.first)
        #expect(decodedEvent.id == "event-1")
        #expect(decodedEvent.url == nil)
        #expect(decodedEvent.links?.map(\.platform) == [.youtube])
        #expect(decodedEvent.links?.map(\.url) == [nil])
        #expect(dashboard.posts.map(\.id) == ["post-1"])
        #expect(dashboard.posts.first?.accountURL == nil)
        #expect(dashboard.videos.map(\.id) == ["video-1"])
        #expect(dashboard.videos.first?.thumbnailURL == nil)
        #expect(dashboard.accountAvatars == ["x:hidden": URL?.none, "x:kept": URL(string: "/media/avatar")])
    }

    @Test func unknownCodesRoundTrip() throws {
        let decoder = JSONDecoder.kanoNavi()
        let status = try decoder.decode(LiveStatus.self, from: Data("\"future\"".utf8))
        let platform = try decoder.decode(EventPlatform.self, from: Data("\"new-platform\"".utf8))
        let eventState = try decoder.decode(EventState.self, from: Data("\"new-state\"".utf8))
        #expect(status == .unknown("future"))
        #expect(platform == .unknown("new-platform"))
        #expect(eventState == .unknown("new-state"))
    }

    @Test func eventStateDecodesOngoing() throws {
        let state = try JSONDecoder.kanoNavi().decode(EventState.self, from: Data("\"ongoing\"".utf8))

        #expect(state == .ongoing)
        #expect(state.rawValue == "ongoing")
    }

    @Test func postMonthsNameTheArchiveAccounts() throws {
        let decoder = JSONDecoder.kanoNavi()
        let response = try decoder.decode(PostMonthsResponse.self, from: fixture("post-months"))

        #expect(
            response.accounts
                == PostArchiveAccounts(x: ["kano_example", "archive_example"], bilibili: ["10001"]))
        #expect(throws: DecodingError.self) {
            try decoder.decode(PostMonthsResponse.self, from: Data(#"{"months":[],"revision":1}"#.utf8))
        }
    }

    @Test func mediaKindDecodesKnownAndNewCodesAndMayBeMissing() throws {
        let decoder = JSONDecoder.kanoNavi()
        func kind(_ field: String) throws -> MediaKind? {
            let json = #"{"status":"ready","url":"https://example.com/media/a""# + field + "}"
            return try decoder.decode(MediaItem.self, from: Data(json.utf8)).kind
        }

        #expect(try kind(#","kind":"photo""#) == .photo)
        #expect(try kind(#","kind":"video""#) == .video)
        #expect(try kind(#","kind":"gif""#) == .gif)
        #expect(try kind(#","kind":"sticker""#) == .unknown("sticker"))
        #expect(try kind("") == nil)
    }

    @Test func postNamesTheAccountsThatRepostedIt() throws {
        let decoder = JSONDecoder.kanoNavi()
        func repostedBy(_ field: String) throws -> [String]? {
            let json =
                #"{"id":"1","source":"x","accountHandle":"artist_example","publishedAt":"2026-11-10T01:00:00Z","#
                + #""text":"","url":"https://example.com/post/1","media":[],"mediaStatus":"none","promoted":true"#
                + field + "}"
            return try decoder.decode(Post.self, from: Data(json.utf8)).repostedBy
        }

        #expect(
            try repostedBy(#","repostedBy":["kano_example","kano_sub"]"#) == ["kano_example", "kano_sub"])
        #expect(try repostedBy(#","repostedBy":[]"#) == [])
        #expect(try repostedBy("") == nil)
    }

    @Test func postMarksItsDeletionOnXOnlyWhenTheKeyIsThere() throws {
        let decoder = JSONDecoder.kanoNavi()
        func deletedOnX(_ field: String) throws -> Bool? {
            let json =
                #"{"id":"1","source":"x","accountHandle":"kano_example","publishedAt":"2026-11-10T01:00:00Z","#
                + #""text":"","url":"https://example.com/post/1","media":[],"mediaStatus":"none""#
                + field + "}"
            return try decoder.decode(Post.self, from: Data(json.utf8)).deletedOnX
        }

        #expect(try deletedOnX(#","deletedOnX":true"#) == true)
        #expect(try deletedOnX("") == nil)
    }

    @Test func quoteMarksItsDeletionOnXOnlyWhenTheKeyIsThere() throws {
        let decoder = JSONDecoder.kanoNavi()
        func deletedOnX(_ field: String) throws -> Bool? {
            let json = #"{"url":"https://example.com/post/2","unavailable":false,"media":[]"# + field + "}"
            return try decoder.decode(PostQuote.self, from: Data(json.utf8)).deletedOnX
        }

        #expect(try deletedOnX(#","deletedOnX":true"#) == true)
        #expect(try deletedOnX("") == nil)
    }

    @Test func mediaVideoFileDecodesAndMayBeNullOrMissing() throws {
        let decoder = JSONDecoder.kanoNavi()
        func videoURL(_ field: String) throws -> URL? {
            let json = #"{"status":"ready","url":"https://example.com/media/a","kind":"video""# + field + "}"
            return try decoder.decode(MediaItem.self, from: Data(json.utf8)).videoURL
        }

        #expect(
            try videoURL(#","videoUrl":"https://example.com/media/v""#)?.absoluteString
                == "https://example.com/media/v")
        #expect(try videoURL(#","videoUrl":null"#) == nil)
        #expect(try videoURL("") == nil)
    }
}
