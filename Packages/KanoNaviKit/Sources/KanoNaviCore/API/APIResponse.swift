import Foundation

/// A decoded public API response that can validate its contract and resolve media URLs.
public protocol APIResponse: Codable, Sendable {
    /// Validates response requirements that are stricter than JSON decoding.
    func validated() throws

    /// Returns a copy with relative media URLs resolved against the API base URL.
    func resolvingMedia(against baseURL: URL) -> Self
}

extension APIResponse {
    public func validated() throws {}

    public func resolvingMedia(against _: URL) -> Self { self }
}

/// A media address from a response, made absolute against the server's
/// base URL.
///
/// - An absolute address is returned as it is.
/// - The service writes its own routes root-relative (`/media/…`,
///   `/assets/…`), relative to where it is served. They resolve under the
///   base URL's path, as API requests do, so a server behind a path prefix
///   (`https://example.com/kano`) serves `/kano/media/…`.
func resolveKanoMediaURL(_ value: URL?, against baseURL: URL) -> URL? {
    guard let value else { return nil }
    guard value.scheme == nil else { return value }
    let relative = value.absoluteString
    guard relative.hasPrefix("/"), relative.hasPrefix("//") == false else {
        return URL(string: relative, relativeTo: baseURL)?.absoluteURL
    }
    var basePath = baseURL.path(percentEncoded: true)
    while basePath.hasSuffix("/") {
        basePath.removeLast()
    }
    return URL(string: basePath + relative, relativeTo: baseURL)?.absoluteURL
}

/// An `accountAvatars` map with its relative media paths resolved against
/// the API base URL. A hidden avatar's `nil` stays `nil`.
func resolveKanoAccountAvatars(_ value: [String: URL?], against baseURL: URL) -> [String: URL?] {
    value.mapValues { url in url.map { resolveKanoMediaURL($0, against: baseURL) ?? $0 } }
}
