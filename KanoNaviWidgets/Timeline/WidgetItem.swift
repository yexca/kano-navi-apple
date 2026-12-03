import Foundation
import KanoNaviComponents
import KanoNaviCore

/// One calendar entry as the widgets show it: an event's start, or a sale's
/// opening or closing, with its title already resolved for the content
/// language.
nonisolated struct WidgetItem: Equatable, Identifiable, Sendable {
    /// Unique within a schedule: the event ID plus the entry's position.
    var id: String
    var eventID: String
    var title: String
    /// The Japan date the entry is listed on.
    var day: JapanDate
    /// The entry's instant; `nil` when the server only knows the date.
    var startsAt: Date?
    /// How precise `startsAt` is: `exact`, `approximate`, `date` or
    /// `unknown`. Only entries with a clock time show one.
    var timePrecision = "exact"
    /// When the event ends. Sale entries have none; their closing is an
    /// entry of its own.
    var endsAt: Date?
    var saleMark: SaleMark?
    var state: EventState
    /// The entry's color family, as in the app's calendar.
    var tag: ScheduleTag

    /// The state a lead entry shows.
    enum Status: Equatable, Sendable {
        /// The server marks it live.
        case live
        /// The server marks it in progress.
        case ongoing
        /// Its start has passed since the server listed it as upcoming.
        case started
        /// It is still ahead.
        case next
    }

    var isMembers: Bool { tag == .member }
    var isCancelled: Bool { state == .cancelled }
    var isCancellationSuspected: Bool { state == .cancellationReview }

    /// The event this entry belongs to, opened by tapping it.
    var url: URL { WidgetDeepLink.event(eventID) }

    /// Whether the server marks the event live and it has not reached its end.
    func isLive(at now: Date) -> Bool {
        guard saleMark == nil, state == .live else { return false }
        return endsAt.map { $0 > now } ?? true
    }

    /// Whether the server marks the event in progress, such as an offline
    /// event between its start and its end, and it has not reached its end.
    func isOngoing(at now: Date) -> Bool {
        guard saleMark == nil, state == .ongoing, let endsAt else { return false }
        return endsAt > now
    }

    /// Whether the event's start has passed while the read the timeline came
    /// from still listed it as upcoming, and it has not reached its end, or
    /// ``startedWithoutEnd`` after its start when it has none. Only the next
    /// read says whether it went live, so until then it is neither live nor
    /// past.
    func isStarted(at now: Date) -> Bool {
        guard let startsAt, let startedUntil else { return false }
        return startsAt <= now && now < startedUntil
    }

    /// How long an entry stays started without an end: the service's grace
    /// for a timed stream without one.
    static let startedWithoutEnd: TimeInterval = 3 * 60 * 60

    /// When an event the server listed as upcoming stops being started.
    private var startedUntil: Date? {
        guard saleMark == nil, state == .upcoming, let startsAt else { return nil }
        return endsAt ?? startsAt.addingTimeInterval(Self.startedWithoutEnd)
    }

    /// How a lead entry's state reads at `now`.
    func status(at now: Date) -> Status {
        if isLive(at: now) {
            .live
        } else if isOngoing(at: now) {
            .ongoing
        } else if isStarted(at: now) {
            .started
        } else {
            .next
        }
    }

    /// Whether the entry's time has passed. A date-only entry stays current
    /// for its whole Japan day, and an entry in progress or started until its
    /// end.
    func isPast(at now: Date) -> Bool {
        if isOngoing(at: now) || isStarted(at: now) {
            false
        } else if let startsAt {
            startsAt <= now
        } else {
            day < JapanDate.date(from: now)
        }
    }

    /// The instants at which this entry changes how the widgets show it.
    var transitionDates: [Date] {
        if let startsAt {
            return [startsAt, endsAt ?? startedUntil].compactMap(\.self)
        }
        return [JapanTime.startOfDay(day), JapanTime.startOfDay(day.addingDays(1)), endsAt]
            .compactMap(\.self)
    }
}
