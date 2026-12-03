import Foundation

public enum APIError: Error, Equatable, Sendable {
    case offline
    case http(status: Int)
    case decoding(String)
    case incompatible
    case cancelled
}

extension APIError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .offline: "Offline"
        case .http(let status): "HTTP " + String(status)
        case .decoding(let message): "Decoding failed: " + message
        case .incompatible: "Incompatible response"
        case .cancelled: "Cancelled"
        }
    }
}

extension Error {
    /// Whether the error stands for a cancelled task or request rather than a
    /// failure: `CancellationError`, `APIError.cancelled` or a cancelled
    /// `URLError`. A cancelled read is never answered from the cache.
    var isCancellation: Bool {
        switch self {
        case is CancellationError: true
        case let error as APIError: error == .cancelled
        case let error as URLError: error.code == .cancelled
        default: false
        }
    }
}
