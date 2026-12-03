import Foundation

/// Why a revision stream ended or could not be opened.
public enum RevisionStreamError: Error, Equatable, Sendable {
    /// The server rejected or disabled the stream (such as HTTP 503 or 404)
    /// and may have supplied a `Retry-After` delay in seconds.
    case unavailable(retryAfter: TimeInterval?)
    /// The connection failed or closed, or a server error other than 503
    /// (such as a proxy's 502) answered it.
    case disconnected
}
