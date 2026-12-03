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
}
