import Foundation
import Testing

@testable import KanoNaviCore

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// How the revision stream reports an HTTP status other than `200`: a gateway
/// error counts as a failed connection, which the store retries, and `503`
/// or a `Retry-After` says the stream is off for a while. A stub protocol
/// answers every request; nothing reaches the network.
@Suite(.timeLimit(.minutes(1)))
struct RevisionStreamStatusTests {
    @Test(arguments: [
        "https://http-500.example.com", "https://http-502.example.com", "https://http-504.example.com",
    ])
    func aGatewayErrorIsAFailedConnection(base: String) async throws {
        await #expect(throws: RevisionStreamError.disconnected) {
            try await connect(base: base)
        }
    }

    @Test func serviceUnavailableTurnsTheStreamOff() async throws {
        await #expect(throws: RevisionStreamError.unavailable(retryAfter: nil)) {
            try await connect(base: "https://http-503.example.com")
        }
    }

    @Test(arguments: [
        ("https://http-503-retry-120.example.com", 120.0),
        ("https://http-502-retry-600.example.com", 600.0),
    ])
    func aRetryAfterTurnsTheStreamOffForThatLong(base: String, seconds: TimeInterval) async throws {
        await #expect(throws: RevisionStreamError.unavailable(retryAfter: seconds)) {
            try await connect(base: base)
        }
    }

    @Test func aMissingStreamTurnsTheStreamOff() async throws {
        await #expect(throws: RevisionStreamError.unavailable(retryAfter: nil)) {
            try await connect(base: "https://http-404.example.com")
        }
    }

    /// Reads the stream to its end.
    private func connect(base: String) async throws {
        let baseURL = try #require(URL(string: base))
        let stream = URLSessionRevisionStream(baseURL: baseURL, session: StatusURLProtocol.session())
        for try await _ in stream.connect() {}
    }
}
