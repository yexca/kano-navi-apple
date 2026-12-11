import Foundation
import Testing

@testable import KanoNaviCore

/// A client built from an address only talks to a server over HTTPS.
struct APIClientBaseURLTests {
    @Test(arguments: [
        "http://api.example.com",
        "ftp://api.example.com",
        "https:///api",
        "https:api.example.com",
        "https://",
    ])
    func anAddressWithoutHTTPSOrAHostIsRejected(rawValue: String) throws {
        let url = try #require(URL(string: rawValue))

        #expect(throws: AppConfigurationError.invalidAPIBaseURL(rawValue)) {
            try APIClient(baseURL: url, transport: SequenceTransport([]), cache: MemoryResponseCache())
        }
    }

    @Test(arguments: ["https://api.example.com", "HTTPS://api.example.com/kano/"])
    func anHTTPSAddressWithAHostIsAccepted(rawValue: String) throws {
        let url = try #require(URL(string: rawValue))

        let client = try APIClient(
            baseURL: url, transport: SequenceTransport([]), cache: MemoryResponseCache())

        #expect(client.baseURL == url)
    }
}
