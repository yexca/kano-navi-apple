import Foundation

public enum EventState: UnknownCode {
    case upcoming
    case live
    /// A timed entry without a broadcast on air, such as an offline event,
    /// between its start and its end.
    case ongoing
    case open
    case done
    case pending
    case cancelled
    case cancellationReview
    case unknown(String)

    public static let knownValues: [String: EventState] = [
        "upcoming": .upcoming,
        "live": .live,
        "ongoing": .ongoing,
        "open": .open,
        "done": .done,
        "pending": .pending,
        "cancelled": .cancelled,
        "cancellation_review": .cancellationReview,
    ]

    public static func unknownValue(_ rawValue: String) -> EventState {
        .unknown(rawValue)
    }

    public var rawValue: String {
        switch self {
        case .upcoming: "upcoming"
        case .live: "live"
        case .ongoing: "ongoing"
        case .open: "open"
        case .done: "done"
        case .pending: "pending"
        case .cancelled: "cancelled"
        case .cancellationReview: "cancellation_review"
        case .unknown(let value): value
        }
    }
}
