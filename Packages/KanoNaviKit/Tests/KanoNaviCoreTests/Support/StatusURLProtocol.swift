import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// A stub `URLProtocol` that never reaches the network and answers every
/// request with the HTTP status its host names: `http-502.example.com`
/// answers `502`, and `http-503-retry-120.example.com` answers `503` with
/// `Retry-After: 120`. The body is empty.
final class StatusURLProtocol: URLProtocol {
    /// An ephemeral session that loads every request through this stub.
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StatusURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let client, let url = request.url else { return }
        let label = url.host()?.split(separator: ".").first ?? ""
        let parts = label.split(separator: "-")
        let status = parts.count >= 2 ? Int(parts[1]) ?? 500 : 500
        var headers = ["Content-Type": "text/plain"]
        if parts.count == 4, parts[2] == "retry" {
            headers["Retry-After"] = String(parts[3])
        }
        let response = HTTPURLResponse(
            url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
        client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
