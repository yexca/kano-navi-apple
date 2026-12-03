import Foundation

/// Schedule entries from one source with the time they were read from the
/// service.
public struct ScheduleEventRead: Equatable, Sendable {
    public var events: [ScheduleEvent]
    /// When the service sent these entries. Entries served from a cache keep
    /// the time they were saved, however late they are loaded.
    public var readAt: Date

    public init(events: [ScheduleEvent], readAt: Date) {
        self.events = events
        self.readAt = readAt
    }
}
