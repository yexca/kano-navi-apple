import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// A stub `URLProtocol` that never reaches the network. The request's host
/// picks the answer:
///
/// - `home.example.com` redirects once to `/moved` on the same host;
/// - `away.example.com` redirects to the same path on `elsewhere.example.org`;
/// - `plain.example.com` redirects to the same path over plain `http`;
/// - anything else answers `200` with a one-event stream, `data: 7`.
final class RedirectingURLProtocol: URLProtocol {
    /// An ephemeral session that loads every request through this stub.
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [RedirectingURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let client, let url = request.url else { return }
        if let target = Self.redirect(of: url) {
            let response = HTTPURLResponse(
                url: url, statusCode: 302, httpVersion: "HTTP/1.1",
                headerFields: ["Location": target.absoluteString])!
            client.urlProtocol(self, wasRedirectedTo: URLRequest(url: target), redirectResponse: response)
            client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client.urlProtocolDidFinishLoading(self)
        } else {
            let response = HTTPURLResponse(
                url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "text/event-stream"])!
            client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client.urlProtocol(self, didLoad: Data("data: 7\n\n".utf8))
            client.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}

    private static func redirect(of url: URL) -> URL? {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        switch url.host() {
        case "home.example.com" where url.path().hasPrefix("/moved") == false:
            components.path = "/moved" + components.path
        case "away.example.com":
            components.host = "elsewhere.example.org"
        case "plain.example.com":
            components.scheme = "http"
        default:
            return nil
        }
        return components.url
    }
}
