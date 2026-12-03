import KanoNaviCore

/// Finds the entry a link names by reading months of the service: the months
/// the app already knows the entry in, then the months around the one on
/// screen and today's, then each later month with entries.
struct ScheduleEventSearch {
    enum Outcome: Equatable {
        /// The entry as the service has it.
        case found(ScheduleEvent)
        /// The service was read and no month searched holds the entry.
        case missing
        /// Some months could not be read from the service.
        case unread
    }

    /// The most later months searched. The service has no read of a single
    /// entry, so each month searched is a read of its own; links name
    /// entries of the coming days, from notifications, widgets and Now, so a
    /// few months with entries find what is further ahead, such as a sale
    /// found at its close, and a link to an entry the service no longer has
    /// costs only a few reads.
    static let laterMonths = 4

    let id: String
    /// Reads a month by its first day; `nil` when it cannot be read.
    let read: @Sendable @MainActor (JapanDate) async -> ScheduleMonthResult?

    private var results: [JapanDate: ScheduleMonthResult] = [:]
    private var hasUnreadMonths = false

    init(id: String, read: @escaping @Sendable @MainActor (JapanDate) async -> ScheduleMonthResult?) {
        self.id = id
        self.read = read
    }

    /// - Parameters:
    ///   - known: The months the app has the entry in. When they cannot be
    ///     read, the search ends there: the app has a copy to open.
    ///   - displayed: The first day of the month on screen.
    ///   - current: The first day of today's month.
    mutating func run(known: [JapanDate], displayed: JapanDate, current: JapanDate) async -> Outcome {
        if let event = await find(in: known) { return .found(event) }
        if hasUnreadMonths || Task.isCancelled { return .unread }

        let next = current.addingMonths(1)
        let nearby = [displayed, displayed.addingMonths(1), current, next, current.addingMonths(-1)]
        if let event = await find(in: nearby) { return .found(event) }

        // An unread month ends the walk: without it the months after it are
        // not known, and a service that cannot be read is not asked again.
        var last = next
        for _ in 0..<Self.laterMonths {
            if Task.isCancelled { break }
            guard let result = results[last], result.isStale == false,
                let later = result.adjacent.next?.firstOfMonth, later > last
            else { break }
            if let event = await find(in: [later]) { return .found(event) }
            last = later
        }
        return hasUnreadMonths ? .unread : .missing
    }

    /// Reads the months not read yet, together, and returns the entry from
    /// one the service answered.
    private mutating func find(in months: [JapanDate]) async -> ScheduleEvent? {
        let unread = Set(months).subtracting(results.keys)
        let reads = await withTaskGroup(of: (JapanDate, ScheduleMonthResult?).self) { [read] group in
            for month in unread {
                group.addTask { (month, await read(month)) }
            }
            var reads: [(JapanDate, ScheduleMonthResult?)] = []
            for await read in group {
                reads.append(read)
            }
            return reads
        }
        var found: ScheduleEvent?
        for (month, result) in reads {
            guard let result else {
                hasUnreadMonths = true
                continue
            }
            results[month] = result
            if result.isStale {
                hasUnreadMonths = true
            } else {
                found = found ?? result.events.first { $0.id == id }
            }
        }
        return found
    }
}
