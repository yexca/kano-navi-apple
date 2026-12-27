import Foundation
import Testing

@testable import KanoNaviCore

/// A request that gets no response says whether the device or the server is
/// the reason.
struct APIClientFailureTests {
    @Test(arguments: [URLError.Code.notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff])
    func aDeviceWithoutAConnectionIsOffline(code: URLError.Code) async throws {
        await #expect(throws: APIError.offline) {
            try await read(failingWith: URLError(code))
        }
    }

    @Test(arguments: [
        URLError.Code.timedOut, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
        .networkConnectionLost, .secureConnectionFailed,
    ])
    func aServerThatDoesNotAnswerIsUnreachable(code: URLError.Code) async throws {
        await #expect(throws: APIError.unreachable) {
            try await read(failingWith: URLError(code))
        }
    }

    private func read(failingWith error: URLError) async throws {
        let client = try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: SequenceTransport([.failure(error)]), cache: MemoryResponseCache())
        _ = try await client.dashboard(days: 1)
    }
}
