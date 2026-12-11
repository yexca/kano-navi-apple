import Foundation
import Testing

@testable import KanoNaviCore

struct ClientCacheTests {
    private func dashboardFixture() throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "dashboard", withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func client(
        transport: any APITransport,
        cache: any ResponseCache = MemoryResponseCache()
    ) throws -> APIClient {
        try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: transport,
            cache: cache
        )
    }

    @Test func dashboardResolvesMediaURLs() async throws {
        let data = try dashboardFixture()
        let transport = FixtureTransport(
            response: TransportResponse(
                data: data,
                statusCode: 200,
                headers: ["etag": "W/\"one\""]
            )
        )
        let dashboard = try await client(transport: transport).dashboard()
        #expect(dashboard.projection.version == 1)
        #expect(dashboard.profile.avatarURL?.absoluteString == "https://api.example.com/media/avatar")
        #expect(
            dashboard.videos.first?.thumbnailURL?.absoluteString == "https://api.example.com/media/thumb")
    }

    @Test func summaryVideosResolveMediaURLs() throws {
        var dashboard = try JSONDecoder.kanoNavi().decode(Dashboard.self, from: dashboardFixture())
        dashboard.summary.latestVideo = dashboard.videos.first
        dashboard.summary.nextStream = dashboard.videos.first
        let baseURL = try #require(URL(string: "https://api.example.com"))
        let resolved = dashboard.resolvingMedia(against: baseURL)
        #expect(
            resolved.summary.latestVideo?.thumbnailURL?.absoluteString
                == "https://api.example.com/media/thumb")
        #expect(
            resolved.summary.nextStream?.thumbnailURL?.absoluteString == "https://api.example.com/media/thumb"
        )
    }

    @Test func etag304KeepsCachedBody() async throws {
        let cache = MemoryResponseCache()
        let first = try client(
            transport: FixtureTransport(
                response: TransportResponse(
                    data: dashboardFixture(),
                    statusCode: 200,
                    headers: ["etag": "etag-1"]
                )
            ),
            cache: cache
        )
        _ = try await first.dashboard()
        let second = try client(
            transport: FixtureTransport(response: TransportResponse(data: Data(), statusCode: 304)),
            cache: cache
        )
        let snapshot = try await second.dashboard()
        #expect(snapshot.meta.revision == 1)
    }

    private let dashboardKey = "https://api.example.com/api/dashboard?days=7"

    @Test func a304SavesTheCachedBodyAgainWithANewFetchTime() async throws {
        let cache = MemoryResponseCache()
        let body = try dashboardFixture()
        await cache.save(
            CachedResponse(body: body, etag: "etag-1", fetchedAt: .distantPast), key: dashboardKey)
        let startedAt = Date()
        let api = try client(
            transport: SequenceTransport([.success(TransportResponse(data: Data(), statusCode: 304))]),
            cache: cache)

        _ = try await api.dashboard()

        let saved = try #require(await cache.load(key: dashboardKey))
        #expect(saved.fetchedAt >= startedAt)
        #expect(saved.fetchedAt <= Date())
        #expect(saved.etag == "etag-1")
        #expect(saved.body == body)
    }

    @Test func readingAnUnreadableCachedEntryRemovesIt() async throws {
        let cache = await cacheUnreadableDashboard()
        let api = try client(transport: SequenceTransport([]), cache: cache)

        #expect(await api.cached(DashboardRequest()) == nil)
        #expect(await cache.load(key: dashboardKey) == nil)
    }

    /// A cached body the app no longer decodes, as after an update changes a
    /// model, under the ETag the service still answers with 304.
    private func cacheUnreadableDashboard() async -> MemoryResponseCache {
        let cache = MemoryResponseCache()
        await cache.save(
            CachedResponse(body: Data("{}".utf8), etag: "old", fetchedAt: .distantPast),
            key: dashboardKey)
        return cache
    }

    @Test func a304ForAnUnreadableCachedBodyAsksOnceMoreWithoutTheETag() async throws {
        let cache = await cacheUnreadableDashboard()
        let transport = SequenceTransport([
            .success(TransportResponse(data: Data(), statusCode: 304)),
            .success(
                TransportResponse(data: try dashboardFixture(), statusCode: 200, headers: ["ETag": "new"])),
        ])

        let dashboard = try await client(transport: transport, cache: cache).dashboard()

        #expect(dashboard.meta.revision == 1)
        let requests = await transport.requests
        #expect(requests.map { $0.value(forHTTPHeaderField: "If-None-Match") } == ["old", nil])
        let saved = try #require(await cache.load(key: dashboardKey))
        #expect(saved.etag == "new")
        #expect(saved.body == (try dashboardFixture()))
    }

    @Test func a304ForAnUnreadableCachedBodyIsNotAskedAgainTwice() async throws {
        let cache = await cacheUnreadableDashboard()
        let transport = SequenceTransport([
            .success(TransportResponse(data: Data(), statusCode: 304)),
            .success(TransportResponse(data: Data(), statusCode: 304)),
            .success(TransportResponse(data: try dashboardFixture(), statusCode: 200)),
        ])

        await #expect(throws: APIError.http(status: 304)) {
            try await client(transport: transport, cache: cache).dashboard()
        }
        #expect(await transport.requestCount() == 2)
    }

    @Test func incompatibleDashboardKeepsNoValue() async throws {
        var object = try #require(
            JSONSerialization.jsonObject(with: dashboardFixture()) as? [String: Any]
        )
        var projection = try #require(object["projection"] as? [String: Any])
        projection["version"] = 2
        object["projection"] = projection
        let body = try JSONSerialization.data(withJSONObject: object)
        let api = try client(
            transport: FixtureTransport(response: TransportResponse(data: body, statusCode: 200))
        )
        await #expect(throws: APIError.incompatible) {
            try await api.dashboard()
        }
    }
}
