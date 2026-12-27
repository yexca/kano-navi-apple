import Foundation

public enum APIError: Error, Equatable, Sendable {
    /// The device has no connection to the internet.
    case offline
    /// The device is connected, but no response arrived from the server.
    case unreachable
    case http(status: Int)
    case decoding(String)
    case incompatible
    case cancelled
}

extension APIError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .offline: "Offline"
        case .unreachable: "Unreachable"
        case .http(let status): "HTTP " + String(status)
        case .decoding(let message): "Decoding failed: " + message
        case .incompatible: "Incompatible response"
        case .cancelled: "Cancelled"
        }
    }
}

extension URLError {
    /// Whether the request failed because the device has no connection to
    /// the internet, rather than because the server did not answer.
    var isDeviceOffline: Bool {
        switch code {
        case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff: true
        default: false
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
