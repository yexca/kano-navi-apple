import KanoNaviComponents
import KanoNaviCore

/// A sale open across several days, drawn as one bar in the wide month grid
/// from its opening to its close. Its days are the ones the service places
/// the sale's opening and closing calendar entries on; a deadline or a sale
/// opening and closing on one day is no period.
nonisolated struct ScheduleSalePeriod: Identifiable, Equatable, Sendable {
    let event: ScheduleEvent
    /// The day of the opening entry.
    let start: JapanDate
    /// The day of the closing entry, after `start`.
    let end: JapanDate
    /// The IDs of the two day entries the bar stands for, as
    /// ``ScheduleDayEntry`` names them.
    let entryIDs: Set<String>

    var id: String { event.id }

    init?(event: ScheduleEvent) {
        let entries = event.displayCalendarEntries.enumerated()
        guard let opening = entries.first(where: { $0.element.saleMark == .opens }),
            let closing = entries.first(where: { $0.element.saleMark == .closes }),
            closing.element.startsOn > opening.element.startsOn
        else { return nil }
        self.event = event
        start = opening.element.startsOn
        end = closing.element.startsOn
        entryIDs = ["\(event.id)#\(opening.offset)", "\(event.id)#\(closing.offset)"]
    }

    /// Whether the period covers any day from `first` through `last`.
    func overlaps(from first: JapanDate, through last: JapanDate) -> Bool {
        start <= last && end >= first
    }

    /// The columns, 0 to 6, the period covers in a row of days, or `nil`
    /// when it covers none of them. Blank places count as outside.
    func columns(in days: [JapanDate?]) -> ClosedRange<Int>? {
        let covered = days.indices.filter { index in
            guard let day = days[index] else { return false }
            return day >= start && day <= end
        }
        guard let first = covered.first, let last = covered.last else { return nil }
        return first...last
    }

    /// The periods among `events`, each once, by opening day.
    static func periods(of events: [ScheduleEvent]) -> [Self] {
        merged([events.compactMap(ScheduleSalePeriod.init(event:))])
    }

    /// The periods of several months, each once though a period opening in
    /// one month and closing in another is listed by both, by opening day
    /// and longer first.
    static func merged(_ lists: [[Self]]) -> [Self] {
        var seen: Set<String> = []
        return lists.joined()
            .filter { seen.insert($0.id).inserted }
            .sorted { lhs, rhs in
                if lhs.start != rhs.start { return lhs.start < rhs.start }
                if lhs.end != rhs.end { return lhs.end > rhs.end }
                return lhs.id < rhs.id
            }
    }
}
