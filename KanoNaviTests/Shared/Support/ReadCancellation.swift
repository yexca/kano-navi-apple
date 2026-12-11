import KanoNaviCore
import Testing

/// The two ways a read ends when it is cancelled: the task's
/// `CancellationError`, or `APIError.cancelled`, which the API client throws
/// for a cancelled request. Neither is a failure to show.
enum ReadCancellation: CaseIterable, Sendable, CustomTestStringConvertible {
    case task
    case client

    var error: any Error {
        switch self {
        case .task: CancellationError()
        case .client: APIError.cancelled
        }
    }

    var testDescription: String {
        switch self {
        case .task: "CancellationError"
        case .client: "APIError.cancelled"
        }
    }
}
