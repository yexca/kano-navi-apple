import Foundation

/// Which HTTP redirects a request may follow.
///
/// A refused redirect is not followed: the request ends with the redirect
/// response itself, which callers treat as a failed read.
public enum RedirectPolicy: Sendable, Equatable {
    /// An API read from the selected server: only to an HTTPS address on the
    /// same host and port as the request. The app talks to no other host for
    /// API data.
    case sameServer
    /// A media file: to any HTTPS address. A server may hand out absolute
    /// media addresses on a CDN host, which may redirect again.
    case anyHTTPS

    /// Whether a request first sent to `original` may follow a redirect to
    /// `target`.
    public func allows(redirectTo target: URL?, from original: URL?) -> Bool {
        guard let target, Self.isHTTPS(target) else { return false }
        switch self {
        case .anyHTTPS:
            return true
        case .sameServer:
            guard let original, Self.isHTTPS(original) else { return false }
            return Self.origin(of: target) == Self.origin(of: original)
        }
    }

    /// Whether `url` is an `https` address with a host.
    public static func isHTTPS(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "https" && url.host()?.isEmpty == false
    }

    /// The lowercased host and the port, `443` when none is written.
    private static func origin(of url: URL) -> String {
        "\(url.host()?.lowercased() ?? ""):\(url.port ?? 443)"
    }
}
