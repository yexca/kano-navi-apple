import Foundation
import KanoNaviCore

/// An event as the app last received it.
struct ScheduleEventCopy {
    let event: ScheduleEvent
    /// When the event was received from the service, for a copy from the
    /// cache when the response was saved; `nil` when unknown, which counts as
    /// the earliest.
    let fetchedAt: Date?

    /// The copy received last; the first of those received together.
    static func latest(_ copies: [ScheduleEventCopy]) -> ScheduleEventCopy? {
        copies.max { ($0.fetchedAt ?? .distantPast) < ($1.fetchedAt ?? .distantPast) }
    }
}
