import Foundation
import KanoNaviComponents
import KanoNaviCore
import Observation

/// The Schedule tab's state: the month on screen, the selected Japan date and
/// the loaded months.
///
/// A failed load keeps the month's last good result and records the failure
/// beside it, so the screen shows both.
@Observable
final class ScheduleModel {
    /// Reads the six-week grid of the month containing a date, usually
    /// `CalendarReader.month(containing:)`.
    typealias MonthLoader = @Sendable (JapanDate) async throws -> ScheduleMonthResult
    typealias LinkPatience = @Sendable () async -> Void

    private struct MonthRead {
        let number: Int
        let task: Task<ScheduleMonthResult?, Never>
    }

    /// The first day of the month on screen.
    private(set) var displayedMonth: JapanDate {
        didSet {
            if displayedMonth < browsableMonths.first ?? displayedMonth
                || displayedMonth > browsableMonths.last ?? displayedMonth
            {
                browsableMonths = Self.browsableMonths(today: today, reaching: displayedMonth)
            }
        }
    }
    /// The day whose entries are listed.
    private(set) var selectedDate: JapanDate
    /// Loaded months by their first day.
    private(set) var months: [JapanDate: ScheduleMonthResult] = [:]
    /// Loaded months that may be out of date, since the service changed or
    /// since a read that failed or came from the cache. They stay on screen
    /// and are read again when shown.
    private(set) var staleMonths: Set<JapanDate> = []
    /// Loaded months' entries by day, by the month's first day.
    private(set) var monthDays: [JapanDate: ScheduleMonthDays] = [:]
    /// The months the screen can show, by their first day: five years back
    /// and two years ahead of today, widened to reach the month on screen.
    private(set) var browsableMonths: [JapanDate]
    /// The last failure per month, cleared by a successful load.
    private(set) var failures: [JapanDate: any Error] = [:]
    private(set) var loadingMonths: Set<JapanDate> = []
    /// The newest read running for each month.
    @ObservationIgnored private var inFlight: [JapanDate: MonthRead] = [:]
    /// Reads are numbered in the order they start, so a read is known to have
    /// started before or after a change or a link, and before or after the
    /// read a month shows.
    @ObservationIgnored private var lastRead = 0
    /// The last read started before the service last changed.
    @ObservationIgnored private var lastReadBeforeChange = 0
    /// The read each loaded month shows.
    @ObservationIgnored private var shownReads: [JapanDate: Int] = [:]

    private let loader: MonthLoader
    private let todayProvider: () -> JapanDate
    private let linkPatience: LinkPatience

    /// - Parameter linkPatience: Returns once a link that has a copy of its
    ///   entry to open has waited long enough for the service.
    init(
        loader: @escaping MonthLoader, today: @escaping () -> JapanDate = { .today },
        linkPatience: @escaping LinkPatience = { try? await Task.sleep(for: .seconds(5)) }
    ) {
        self.loader = loader
        self.todayProvider = today
        self.linkPatience = linkPatience
        let today = today()
        displayedMonth = today.firstOfMonth
        selectedDate = today
        browsableMonths = Self.browsableMonths(today: today, reaching: today)
    }

    /// Today's Japan date.
    var today: JapanDate { todayProvider() }

    /// The loaded result for the month on screen.
    var month: ScheduleMonthResult? { months[displayedMonth] }

    /// Whether the month on screen is loading.
    var isLoading: Bool { loadingMonths.contains(displayedMonth) }

    /// The last failure loading the month on screen.
    var failure: (any Error)? { failures[displayedMonth] }

    /// Why the month on screen is not a fresh read, or `nil` when it is.
    var notice: ScheduleNotice? { notice(for: displayedMonth) }

    /// Why a month is not a fresh read, or `nil` when it is or has not been
    /// read yet.
    func notice(for month: JapanDate) -> ScheduleNotice? {
        let result = months[month]
        if failures[month] != nil {
            return result == nil ? .loadFailed : .updateFailed
        }
        guard let result, result.isStale else { return nil }
        return .saved(fetchedAt: result.fetchedAt)
    }

    private static let monthsBack = 60
    private static let monthsAhead = 24

    private static func browsableMonths(today: JapanDate, reaching month: JapanDate) -> [JapanDate] {
        let current = today.firstOfMonth
        let first = min(current.addingMonths(-monthsBack), month.firstOfMonth)
        let last = max(current.addingMonths(monthsAhead), month.firstOfMonth)
        var months: [JapanDate] = []
        var next = first
        while next <= last {
            months.append(next)
            next = next.addingMonths(1)
        }
        return months
    }

    /// The entries on a date, from its month's index once that month loads.
    func entries(on date: JapanDate) -> [ScheduleDayEntry] {
        monthDays[date.firstOfMonth]?.entries(on: date) ?? []
    }

    /// Selects a date and shows its month, since a month shows only its own
    /// days. The wide month grid, which scrolls through every month, selects
    /// without moving to the month.
    func select(_ date: JapanDate, showsItsMonth: Bool = true) {
        if showsItsMonth {
            displayedMonth = date.firstOfMonth
        }
        selectedDate = date
    }

    /// Names `month` as the month on screen, keeping the selection, as the
    /// wide month grid does for the month filling most of its view while it
    /// scrolls.
    func browse(to month: JapanDate) {
        displayedMonth = month.firstOfMonth
    }

    /// Shows the month `offset` months away and selects today in it, or its
    /// first day. Swiping the List mode's month and its VoiceOver actions
    /// page this way.
    func showMonth(offset: Int) {
        showMonth(displayedMonth.addingMonths(offset))
    }

    /// Shows the month of `month` and selects today in it, or its first day.
    /// The month already on screen keeps its selection.
    func showMonth(_ month: JapanDate) {
        let target = month.firstOfMonth
        guard target != displayedMonth else { return }
        displayedMonth = target
        selectedDate = today.isInSameMonth(as: target) ? today : target
    }

    /// Shows today's month with today selected, for the month title.
    func showToday() {
        displayedMonth = today.firstOfMonth
        selectedDate = today
        browsableMonths = Self.browsableMonths(today: today, reaching: today)
    }

    /// Takes a step from the toolbar's ‹ Today › controls or a View menu
    /// command: today's month with today selected, or the month before or
    /// after with today or its first day selected.
    func go(_ step: ScheduleMonthStep) {
        switch step {
        case .today: showToday()
        case .previous, .next: showMonth(step.target(from: displayedMonth, today: today))
        }
    }

    /// Opens a day tapped in a grid mode: its month with the day selected,
    /// in the mode that lists the day's entries.
    func openDay(_ date: JapanDate) -> ScheduleMode {
        displayedMonth = date.firstOfMonth
        selectedDate = date
        return .list
    }

    /// The months to read when `month` is in view, nearest first: it, the
    /// months after and before it, then those two away, so a month drag or
    /// scroll finds its neighbours read and indexed. Months loaded and
    /// current, or loading since the service last changed, are left out.
    func monthsToLoad(around month: JapanDate) -> [JapanDate] {
        let center = month.firstOfMonth
        let nearest = [0, 1, -1, 2, -2].map { center.addingMonths($0) }
        return nearest.filter {
            (months[$0] == nil || staleMonths.contains($0))
                && running($0, startedAfter: lastReadBeforeChange) == nil
        }
    }

    /// Marks every loaded month out of date after the service changed or the
    /// app came back, then reads the month on screen and the months beside it
    /// again; the others are read again when shown. What is on screen, the
    /// selection and the scroll position stay until each read returns. A read
    /// running since before the change leaves its month out of date.
    func reloadAfterChange() async {
        lastReadBeforeChange = lastRead
        staleMonths = Set(months.keys)
        await loadMonths(around: displayedMonth)
    }

    /// Takes in that the app reached the service again, such as with a
    /// dashboard read that succeeded: reads the month on screen and the
    /// months beside it again when their last read failed or came from the
    /// cache. Other such months are read again when shown, and months read
    /// from the service are not read.
    func reloadAfterReconnect() async {
        let behind = Set(months.keys).union(failures.keys).filter { notice(for: $0) != nil }
        guard behind.isEmpty == false else { return }
        let loadedBehind = behind.intersection(months.keys)
        if loadedBehind.isSubset(of: staleMonths) == false {
            staleMonths.formUnion(loadedBehind)
        }
        await loadMonths(around: displayedMonth)
    }

    /// Reads the months around `month` that are not loaded yet, or out of
    /// date, together.
    func loadMonths(around month: JapanDate) async {
        await withTaskGroup(of: Void.self) { group in
            for month in monthsToLoad(around: month) {
                group.addTask { await self.load(month) }
            }
        }
    }

    /// Loads the month on screen unless it is loaded already.
    func loadIfNeeded() async {
        guard months[displayedMonth] == nil || staleMonths.contains(displayedMonth) else { return }
        await load(displayedMonth)
    }

    /// Reloads the month on screen, for pull to refresh and retry.
    func refresh() async {
        await load(displayedMonth)
    }

    /// Loads a month by its first day. A load that starts while another of
    /// the same month runs waits for that request instead of sending its own,
    /// so every caller sees the result when it returns, unless the service
    /// changed since that request was sent.
    func load(_ month: JapanDate) async {
        _ = await read(month, after: lastReadBeforeChange)
    }

    /// The read of `month` running now, if it started after read `number`.
    private func running(_ month: JapanDate, startedAfter number: Int) -> MonthRead? {
        guard let running = inFlight[month], running.number > number else { return nil }
        return running
    }

    /// Reads a month and returns what it shows, or `nil` when it could not be
    /// read. It waits for a request already running only when that one
    /// started after read `number`.
    private func read(_ month: JapanDate, after number: Int) async -> ScheduleMonthResult? {
        if let running = running(month, startedAfter: number) {
            return await running.task.value
        }
        lastRead += 1
        let number = lastRead
        let request = MonthRead(number: number, task: Task { await perform(month, number: number) })
        inFlight[month] = request
        loadingMonths.insert(month)
        let result = await request.task.value
        if inFlight[month]?.number == number {
            inFlight[month] = nil
            loadingMonths.remove(month)
        }
        return result
    }

    /// Reads a month and shows it, unless a read started later is shown
    /// already.
    private func perform(_ month: JapanDate, number: Int) async -> ScheduleMonthResult? {
        do {
            let result = try await loader(month)
            // Indexed away from the main actor, so a month drag never waits
            // on it; the month and its index then appear together.
            let days = await Task.detached(priority: .userInitiated) {
                ScheduleMonthDays(month: month, events: result.events)
            }.value
            guard number > shownReads[month, default: 0] else { return months[month] }
            shownReads[month] = number
            months[month] = result
            monthDays[month] = days
            // Written only when they change, so views reading them are not
            // redrawn by every load.
            let isOutOfDate = number <= lastReadBeforeChange
            if staleMonths.contains(month) != isOutOfDate {
                if isOutOfDate {
                    staleMonths.insert(month)
                } else {
                    staleMonths.remove(month)
                }
            }
            if failures[month] != nil {
                failures[month] = nil
            }
            return result
        } catch is CancellationError {
            return nil
        } catch APIError.cancelled {
            return nil
        } catch {
            if number > shownReads[month, default: 0] {
                failures[month] = error
            }
            return nil
        }
    }

    /// Finds an event for a deep link by reading the service, so the event
    /// is as the service has it now, selects its first calendar day and
    /// returns it. See ``ScheduleEventSearch`` for the months read. Reads
    /// running since before the link are not waited for.
    ///
    /// When the service cannot be read, or does not answer in time, the copy
    /// received last opens instead: `known`, a loaded month's, or one from a
    /// month the search read from the cache. Nothing is selected for a link
    /// that is cancelled.
    ///
    /// - Parameter known: The event as known outside the schedule, such as in
    ///   the dashboard.
    func focusEvent(id: String, known: ScheduleEventCopy? = nil) async -> ScheduleEvent? {
        let copies = [known].compactMap { $0 } + loadedCopies(id: id)
        let knownMonths = copies.map { Self.calendarDay(of: $0.event).firstOfMonth }
        let lastReadBeforeLink = lastRead
        let search = Task {
            await searchEvent(id: id, knownMonths: knownMonths, after: lastReadBeforeLink)
        }
        let outcome = await outcome(of: search, isLimited: copies.isEmpty == false)
        search.cancel()
        if Task.isCancelled { return nil }
        let event: ScheduleEvent? =
            switch outcome {
            case .found(let event): event
            case .missing: nil
            case .unread, nil: ScheduleEventCopy.latest(copies + loadedCopies(id: id))?.event
            }
        guard let event else { return nil }
        select(Self.calendarDay(of: event))
        return event
    }

    private func searchEvent(
        id: String, knownMonths: [JapanDate], after number: Int
    ) async -> ScheduleEventSearch.Outcome {
        var search = ScheduleEventSearch(id: id) { [weak self] in await self?.read($0, after: number) }
        let outcome = await search.run(
            known: knownMonths, displayed: displayedMonth, current: today.firstOfMonth)
        // The event can be found in the weeks another month's read shares
        // with its own month, which then lists it once read again.
        if case .found(let event) = outcome, Task.isCancelled == false {
            let month = Self.calendarDay(of: event).firstOfMonth
            if let shown = months[month], shown.events.contains(event) == false {
                _ = await read(month, after: number)
            }
        }
        return outcome
    }

    /// What a search found, or `nil` when the link is cancelled or a limited
    /// search takes too long.
    private func outcome(
        of search: Task<ScheduleEventSearch.Outcome, Never>, isLimited: Bool
    ) async -> ScheduleEventSearch.Outcome? {
        let (outcomes, continuation) = AsyncStream.makeStream(of: ScheduleEventSearch.Outcome.self)
        let answer = Task {
            continuation.yield(await search.value)
            continuation.finish()
        }
        let limit: Task<Void, Never>? =
            if isLimited {
                Task { [linkPatience] in
                    await linkPatience()
                    continuation.finish()
                }
            } else {
                nil
            }
        defer {
            answer.cancel()
            limit?.cancel()
        }
        for await outcome in outcomes {
            return outcome
        }
        return nil
    }

    /// An event's copies in the loaded months.
    private func loadedCopies(id: String) -> [ScheduleEventCopy] {
        months.values.compactMap { month in
            month.events.first { $0.id == id }.map {
                ScheduleEventCopy(event: $0, fetchedAt: month.fetchedAt)
            }
        }
    }

    /// The day an event is shown on when it is opened from a link: its first
    /// calendar entry, which is a sale's opening.
    static func calendarDay(of event: ScheduleEvent) -> JapanDate {
        event.displayCalendarEntries.first?.startsOn ?? event.startsOn
    }
}
