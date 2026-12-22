import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct LazyValueTests {
    @Test func buildsOnceAndOnlyWhenRead() {
        var builds = 0
        let lazy = LazyValue {
            builds += 1
            return builds
        }
        #expect(builds == 0)

        #expect(lazy.value == 1)
        #expect(lazy.value == 1)
        #expect(builds == 1)
    }

    /// The tabs' views make these screens again each time the dashboard
    /// changes, on the main actor; only the first one's model is kept.
    @Test func makingATimelineScreenReadsNoCache() throws {
        let cache = CountingResponseCache()
        let client = try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: ClosureTransport { _ in throw APIError.offline }, cache: cache)

        for revision in 1...3 {
            _ = PostTimelineScreen(client: client, revision: revision, avatarFallback: PostAvatarFallback())
            _ = VideoTimelineScreen(client: client, revision: revision)
        }

        #expect(cache.immediateReads == 0)
    }
}
