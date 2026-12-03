import Foundation
import Testing

@testable import KanoNaviCore

/// A listing that claims another page after every page fails its read after
/// a bounded number of pages instead of being read forever.
@Suite(.timeLimit(.minutes(1)))
struct CalendarReaderPaginationTests {
    /// Counts the pages asked for and answers each with a page that claims
    /// another after it. Past `giveUp` pages it fails as offline, so a reader
    /// that never stops ends quickly with the wrong error.
    private actor EndlessListing: APITransport {
        let total: Int
        let pageSize: Int?
        let totalPages: Int?
        let giveUp = 200
        private(set) var requests = 0

        init(_ listing: Listing) {
            total = listing.total
            pageSize = listing.pageSize
            totalPages = listing.totalPages
        }

        func send(_ request: URLRequest) async throws -> TransportResponse {
            requests += 1
            guard requests <= giveUp else { throw URLError(.notConnectedToInternet) }
            var body: [String: Any] = [
                "events": [], "total": total, "page": requests, "hasNext": true, "revision": 1,
            ]
            body["pageSize"] = pageSize
            body["totalPages"] = totalPages
            return TransportResponse(
                data: try JSONSerialization.data(withJSONObject: body), statusCode: 200)
        }
    }

    struct Listing: Sendable, CustomTestStringConvertible {
        var total: Int
        var pageSize: Int? = nil
        var totalPages: Int? = nil
        /// The pages read before the read fails.
        var pages: Int

        var testDescription: String {
            "total \(total), pageSize \(pageSize.map(String.init) ?? "-"), "
                + "totalPages \(totalPages.map(String.init) ?? "-")"
        }
    }

    /// The last page is `totalPages`; without it, `total` at the page's own
    /// size, else at the 100 the reader asks for; never past 50 pages.
    @Test(arguments: [
        Listing(total: 1, pages: 1),
        Listing(total: 250, pages: 3),
        Listing(total: 250, pageSize: 50, pages: 5),
        Listing(total: 1_000_000, pages: 50),
        Listing(total: 1, totalPages: 2, pages: 2),
    ])
    func aListingThatNeverEndsFailsAfterItsLastPage(_ listing: Listing) async throws {
        let transport = EndlessListing(listing)
        let reader = CalendarReader(
            client: try APIClient(
                baseURL: try #require(URL(string: "https://api.example.com")), transport: transport,
                cache: MemoryResponseCache()))
        let from = JapanDate(year: 2026, month: 11, day: 10)

        await #expect(throws: APIError.decoding("Invalid calendar pagination")) {
            try await reader.readResult(from: from, to: from.addingDays(13))
        }
        #expect(await transport.requests == listing.pages)
    }
}
