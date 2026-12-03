import Foundation
import Testing

@testable import KanoNaviCore

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// API reads follow redirects only on their own HTTPS server; media follows
/// them to any HTTPS address. Every hop is checked.
struct RedirectPolicyTests {
    private static let server = URL(string: "https://api.example.com/api/dashboard")!

    @Test(arguments: [
        "https://api.example.com/api/dashboard?v=2",
        "https://API.example.com/other",
        "https://api.example.com:443/api",
    ])
    func anAPIReadFollowsARedirectOnItsOwnServer(target: String) throws {
        let url = try #require(URL(string: target))

        #expect(RedirectPolicy.sameServer.allows(redirectTo: url, from: Self.server))
    }

    @Test(arguments: [
        "http://api.example.com/api/dashboard",
        "https://cdn.example.org/api/dashboard",
        "https://api.example.com.example.net/api",
        "https://api.example.com:8443/api",
        "kanonavi://schedule",
        "https:///api",
    ])
    func anAPIReadRefusesARedirectAnywhereElse(target: String) throws {
        let url = try #require(URL(string: target))

        #expect(RedirectPolicy.sameServer.allows(redirectTo: url, from: Self.server) == false)
    }

    @Test func anAPIReadFromAPlainAddressFollowsNoRedirect() throws {
        let original = try #require(URL(string: "http://api.example.com/api"))
        let target = try #require(URL(string: "https://api.example.com/api"))

        #expect(RedirectPolicy.sameServer.allows(redirectTo: target, from: original) == false)
    }

    @Test(arguments: ["https://cdn.example.org/media/a.jpg", "https://api.example.com/media/a.jpg"])
    func mediaFollowsARedirectToAnyHTTPSHost(target: String) throws {
        let url = try #require(URL(string: target))

        #expect(RedirectPolicy.anyHTTPS.allows(redirectTo: url, from: Self.server))
    }

    @Test(arguments: ["http://cdn.example.org/media/a.jpg", "ftp://cdn.example.org/a.jpg", "data:,x"])
    func mediaRefusesARedirectToAnythingButHTTPS(target: String) throws {
        let url = try #require(URL(string: target))

        #expect(RedirectPolicy.anyHTTPS.allows(redirectTo: url, from: Self.server) == false)
    }

    @Test func noTargetIsRefused() {
        #expect(RedirectPolicy.anyHTTPS.allows(redirectTo: nil, from: Self.server) == false)
        #expect(RedirectPolicy.sameServer.allows(redirectTo: nil, from: Self.server) == false)
    }

    /// The delegate hands a redirect back to the session only when its policy
    /// allows the hop from the task's first request.
    @Test func theGuardFollowsOnlyWhatItsPolicyAllows() async throws {
        let task = URLSession.shared.dataTask(with: URLRequest(url: Self.server))
        defer { task.cancel() }
        let guardian = RedirectGuard(policy: .sameServer)
        let response = try #require(
            HTTPURLResponse(url: Self.server, statusCode: 302, httpVersion: nil, headerFields: nil))
        let home = URLRequest(url: try #require(URL(string: "https://api.example.com/api/v2")))
        let away = URLRequest(url: try #require(URL(string: "https://elsewhere.example.org/api")))

        let followed = await guardian.urlSession(
            .shared, task: task, willPerformHTTPRedirection: response, newRequest: home)
        let refused = await guardian.urlSession(
            .shared, task: task, willPerformHTTPRedirection: response, newRequest: away)

        #expect(followed == home)
        #expect(refused == nil)
    }
}
