import Foundation
import Testing

@testable import KanoNaviCore

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The API transport and the revision stream follow a redirect only on the
/// server they were sent to. A stub protocol answers every request; nothing
/// reaches the network.
@Suite(.timeLimit(.minutes(1)))
struct RedirectTransportTests {
    private let transport = URLSessionTransport(session: RedirectingURLProtocol.session())

    @Test func anAPIReadFollowsARedirectOnItsOwnServer() async throws {
        let url = try #require(URL(string: "https://home.example.com/api/dashboard"))

        let response = try await transport.send(URLRequest(url: url))

        #expect(response.statusCode == 200)
    }

    @Test(arguments: ["https://away.example.com/api/dashboard", "https://plain.example.com/api/dashboard"])
    func anAPIReadStopsAtARedirectAnywhereElse(address: String) async throws {
        let url = try #require(URL(string: address))

        let response = try await transport.send(URLRequest(url: url))

        #expect(response.statusCode == 302)
    }

    @Test func theRevisionStreamFollowsARedirectOnItsOwnServer() async throws {
        let messages = try await firstMessage(base: "https://home.example.com")

        #expect(messages == [.revision(7)])
    }

    @Test func theRevisionStreamStopsAtARedirectToAnotherHost() async throws {
        await #expect(throws: RevisionStreamError.unavailable(retryAfter: nil)) {
            _ = try await firstMessage(base: "https://away.example.com")
        }
    }

    /// The stream's messages up to its first revision.
    private func firstMessage(base: String) async throws -> [RevisionStreamMessage] {
        let baseURL = try #require(URL(string: base))
        let stream = URLSessionRevisionStream(baseURL: baseURL, session: RedirectingURLProtocol.session())
        var messages: [RevisionStreamMessage] = []
        for try await message in stream.connect() {
            try Task.checkCancellation()
            messages.append(message)
            if case .revision = message { break }
        }
        return messages
    }
}
