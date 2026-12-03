import Foundation

public struct CalendarReader: Sendable {
    public let client: APIClient
    public init(client: APIClient) { self.client = client }

    /// Reads every page of a range from the service, falling back to the
    /// cached pages when the service cannot be read. Use
    /// `readResult(from:to:needing:)` to learn whether the fallback was used.
    public func read(from: JapanDate, to: JapanDate) async throws -> CalendarPage {
        try await readResult(from: from, to: to).page
    }

    /// Reads every page of a range from the service. When that fails, returns
    /// the cached pages marked `isFromCache`; with nothing cached, rethrows
    /// the service's error.
    ///
    /// The range's own cached pages always come first. A range that starts
    /// today moves every Japan midnight and leaves its cached copy under the
    /// earlier dates, so without its own pages the cached range of the same
    /// length that started the fewest days earlier and still covers `from`
    /// stands in, limited to the days asked for; the last days are then
    /// missing. Such a range is read only on its own first day, so the latest
    /// start is also the latest read. A cancelled read never falls back to
    /// an earlier range.
    ///
    /// - Parameter needed: The first day an earlier range must still cover
    ///   to stand in, `from` when `nil`. A range whose first days only keep
    ///   entries still under way, such as the widget's, names a later day.
    public func readResult(from: JapanDate, to: JapanDate, needing needed: JapanDate? = nil)
        async throws -> CalendarReadResult
    {
        do {
            return try await readOwnResult(from: from, to: to)
        } catch {
            if error.isCancellation || Task.isCancelled { throw APIError.cancelled }
            guard let earlier = await earlierCachedResult(from: from, to: to, needing: needed ?? from)
            else { throw error }
            return earlier
        }
    }

    /// The range as cached on this device, marked `isFromCache`, without
    /// asking the service: its own pages, else an earlier range's as in
    /// `readResult(from:to:needing:)`; `nil` when neither is cached
    /// completely. A screen shows it while its first read of the service
    /// runs.
    public func cachedResult(from: JapanDate, to: JapanDate) async -> CalendarReadResult? {
        if let own = await ownCachedResult(from: from, to: to) { return own }
        return await earlierCachedResult(from: from, to: to, needing: from)
    }

    /// The range as cached on this device, like `cachedResult(from:to:)`,
    /// read on the caller's thread without waiting, so a screen can show it
    /// on its first frame; `nil` when nothing complete is cached or the cache
    /// cannot answer at once.
    public func cachedResultImmediately(from: JapanDate, to: JapanDate) -> CalendarReadResult? {
        if let own = ownCachedResultImmediately(from: from, to: to) { return own }
        for range in earlierRanges(from: from, to: to, needing: from) {
            if let cached = ownCachedResultImmediately(from: range.lowerBound, to: range.upperBound) {
                return cached.limited(to: from...to)
            }
        }
        return nil
    }

    /// Reads a range from the service, falling back to its own cached pages
    /// only, as a Schedule month does: another range's entries would leave
    /// days of the month looking empty. A cancelled read throws
    /// `APIError.cancelled` and is never answered from the cache.
    private func readOwnResult(from: JapanDate, to: JapanDate) async throws -> CalendarReadResult {
        do {
            let page = try await readPages(from: from, to: to)
            return CalendarReadResult(page: page, isFromCache: false, fetchedAt: Date())
        } catch {
            if error.isCancellation || Task.isCancelled { throw APIError.cancelled }
            guard let cached = await ownCachedResult(from: from, to: to) else { throw error }
            return cached
        }
    }

    /// The days asked for of the latest complete cached range that started
    /// earlier; see `readResult(from:to:needing:)`.
    private func earlierCachedResult(from: JapanDate, to: JapanDate, needing needed: JapanDate) async
        -> CalendarReadResult?
    {
        for range in earlierRanges(from: from, to: to, needing: needed) {
            if let cached = await ownCachedResult(from: range.lowerBound, to: range.upperBound) {
                return cached.limited(to: from...to)
            }
        }
        return nil
    }

    /// The ranges of the same length that start before `from` and still cover
    /// `needed`, the latest start first.
    private func earlierRanges(from: JapanDate, to: JapanDate, needing needed: JapanDate)
        -> [ClosedRange<JapanDate>]
    {
        guard (try? CalendarRequest(from: from, to: to).validate()) != nil else { return [] }
        var ranges: [ClosedRange<JapanDate>] = []
        var start = from.addingDays(-1)
        var end = to.addingDays(-1)
        while end >= max(needed, from) {
            ranges.append(start...end)
            start = start.addingDays(-1)
            end = end.addingDays(-1)
        }
        return ranges
    }

    private func readPages(from: JapanDate, to: JapanDate) async throws -> CalendarPage {
        var merger = PageMerger()
        while true {
            let request = CalendarRequest(from: from, to: to, page: merger.nextPage)
            if let merged = try merger.add(try await client.send(request), pageSize: request.pageSize) {
                return merged
            }
        }
    }

    /// The cached pages of exactly this range with the oldest page's fetch
    /// time, or `nil` when any page is missing or unreadable.
    private func ownCachedResult(from: JapanDate, to: JapanDate) async -> CalendarReadResult? {
        var merger = PageMerger()
        var oldest = Date.distantFuture
        while true {
            let request = CalendarRequest(from: from, to: to, page: merger.nextPage)
            guard let cached = await client.cachedValue(request) else { return nil }
            oldest = min(oldest, cached.fetchedAt)
            do {
                if let merged = try merger.add(cached.value, pageSize: request.pageSize) {
                    return CalendarReadResult(page: merged, isFromCache: true, fetchedAt: oldest)
                }
            } catch {
                return nil
            }
        }
    }

    /// `ownCachedResult(from:to:)` read on the caller's thread without
    /// waiting.
    private func ownCachedResultImmediately(from: JapanDate, to: JapanDate) -> CalendarReadResult? {
        var merger = PageMerger()
        var oldest = Date.distantFuture
        while true {
            let request = CalendarRequest(from: from, to: to, page: merger.nextPage)
            guard let cached = client.cachedValueImmediately(request) else { return nil }
            oldest = min(oldest, cached.fetchedAt)
            do {
                if let merged = try merger.add(cached.value, pageSize: request.pageSize) {
                    return CalendarReadResult(page: merged, isFromCache: true, fetchedAt: oldest)
                }
            } catch {
                return nil
            }
        }
    }

    /// Today and the 13 Japan days after it, as `widgetRange(from:to:now:)`
    /// reads them.
    public func widgetRange(today: JapanDate = .today, now: Date = Date()) async throws
        -> WidgetCalendarResult
    {
        try await widgetRange(from: today, to: today.addingDays(13), now: now)
    }

    /// The entries of the Japan days `from` through `to`, read as in
    /// `readResult(from:to:needing:)`, with the next instant after `now` at
    /// which one changes.
    public func widgetRange(
        from: JapanDate, to: JapanDate, needing needed: JapanDate? = nil, now: Date = Date()
    ) async throws -> WidgetCalendarResult {
        let read = try await readResult(from: from, to: to, needing: needed)
        return WidgetCalendarResult(
            events: read.page.events,
            calendarEntries: read.page.events.flatMap { $0.view.calendarEntries },
            nextTransitionAt: nextTransition(in: read.page, after: now), fetchedAt: read.fetchedAt,
            isStale: read.isFromCache)
    }

    public func readWidgetRange(today: JapanDate = .today, now: Date = Date()) async throws
        -> WidgetCalendarResult
    {
        try await widgetRange(today: today, now: now)
    }

    public func month(containing date: JapanDate) async throws -> ScheduleMonthResult {
        let dates = date.monthGrid
        let read = try await readOwnResult(from: dates.first ?? date, to: dates.last ?? date)
        return ScheduleMonthResult(
            dates: dates, events: read.page.events, dayCounts: read.page.dayCounts,
            adjacent: read.page.adjacent, isStale: read.isFromCache, fetchedAt: read.fetchedAt)
    }

    public func readMonthGrid(containing date: JapanDate) async throws -> ScheduleMonthResult {
        try await month(containing: date)
    }

    private func nextTransition(in page: CalendarPage, after now: Date) -> Date? {
        page.events.flatMap { event -> [Date] in
            let entryDates = event.view.calendarEntries.flatMap { entry -> [Date] in
                guard entry.startsAt == nil else {
                    return [entry.startsAt].compactMap { $0 }
                }
                return [
                    JapanTime.startOfDay(entry.startsOn),
                    JapanTime.startOfDay(entry.startsOn.addingDays(1)),
                ].compactMap { $0 }
            }
            var dates = [event.startsAt, event.saleWindow?.startsAt, event.saleWindow?.endsAt]
                .compactMap { $0 }
            if event.liveStatus == .live {
                dates.append(contentsOf: [event.endsAt].compactMap { $0 })
            } else if let endsAt = event.endsAt {
                dates.append(endsAt)
            }
            return dates + entryDates
        }
        .filter { $0 > now }
        .min()
    }
}

extension CalendarReadResult {
    /// The result with its page limited to `days`.
    fileprivate func limited(to days: ClosedRange<JapanDate>) -> CalendarReadResult {
        CalendarReadResult(page: page.limited(to: days), isFromCache: isFromCache, fetchedAt: fetchedAt)
    }
}

/// Merges calendar pages in server order and checks their pagination.
private struct PageMerger {
    /// The most pages one range is read in, whatever a page claims: far more
    /// than a range of at most 42 days fills at 100 entries a page.
    static let pageLimit = 50

    private(set) var nextPage = 1
    private var events: [ScheduleEvent] = []
    private var assets: [ScheduleAsset] = []
    private var dayCounts: [JapanDate: Int] = [:]

    /// Adds the page numbered `nextPage`, asked for `pageSize` entries at a
    /// time. Returns the merged result after the last page, or `nil` when
    /// another page follows.
    ///
    /// The last page is `totalPages`, else the one `total` entries fill at
    /// the page's size, and never beyond `pageLimit`. A page that claims
    /// another after it throws, so a listing that never ends fails its read
    /// instead of passing as a complete range.
    mutating func add(_ page: CalendarPage, pageSize: Int) throws -> CalendarPage? {
        events.append(contentsOf: page.events)
        assets.append(contentsOf: page.scheduleImages)
        for (day, count) in page.dayCounts { dayCounts[day] = count }
        if !page.hasNext {
            return CalendarPage(
                events: events, scheduleImages: assets, adjacent: page.adjacent,
                dayCounts: dayCounts, total: page.total, page: page.page,
                pageSize: page.pageSize, totalPages: page.totalPages, hasNext: false,
                revision: page.revision)
        }
        nextPage += 1
        if nextPage > Self.lastPage(of: page, pageSize: pageSize) {
            throw APIError.decoding("Invalid calendar pagination")
        }
        return nil
    }

    private static func lastPage(of page: CalendarPage, pageSize: Int) -> Int {
        let size = max(page.pageSize ?? pageSize, 1)
        let counted = page.totalPages ?? (max(page.total, 0) + size - 1) / size
        return min(max(counted, 1), pageLimit)
    }
}
