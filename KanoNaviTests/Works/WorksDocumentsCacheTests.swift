import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct WorksDocumentsCacheTests {
    let cache = WorksDocumentsCache()

    private func client(_ address: String) throws -> APIClient {
        try APIClient(
            baseURL: try #require(URL(string: address)),
            transport: ClosureTransport { _ in TransportResponse(data: Data(), statusCode: 500) },
            cache: MemoryResponseCache())
    }

    @Test func theSameServerSharesItsDocuments() throws {
        let first = cache.documents(for: try client("https://api.example.com"))
        let second = cache.documents(for: try client("https://api.example.com"))

        #expect(first === second)
    }

    @Test func anotherServerStartsOver() throws {
        let first = cache.documents(for: try client("https://api.example.com"))
        let other = cache.documents(for: try client("https://api.example.org"))

        #expect(first !== other)
        #expect(other.baseURL == URL(string: "https://api.example.org"))
    }
}
