import Foundation
import KanoNaviCore
import Observation

/// The video timeline's state: every dated video newest first, from the
/// newest or from the last day of a chosen month, paged as the list scrolls
/// and narrowed on the device by kind and platform.
///
/// When the service reports a new data revision, the pages loaded for the
/// timeline on screen are read again from the first and replace its listing
/// at once; until then the listing stays as it is. Other starts read at an
/// earlier revision are read again when shown.
///
/// A failed read keeps what was loaded before and records the failure beside
/// it, so a screen shows both. A read the service could not answer may come
/// from the cache on this device; the listing says so and when it was read.
@Observable
final class VideoTimelineModel {
    /// Reads the month index, usually `/api/videos/months` with the cache
    /// fallback.
    typealias MonthsLoader = @Sendable () async throws -> ArchiveMonthIndex
    /// Reads one page of the timeline.
    typealias PageLoader = @Sendable (VideoTimelineQuery) async throws -> ArchivePage<Video>

    /// The videos a filter should show before `fill()` stops reading further
    /// pages; the list reads more as it scrolls.
    static let minimumShown = 10

    /// The month index for the month menu, or `nil` before it has loaded.
    private(set) var index: ArchiveMonthIndex?
    /// The month the timeline on screen starts at, or `nil` for the newest
    /// video. Its first page loads with `loadIfNeeded()`.
    var start: ArchiveMonthKey? {
        didSet {
            guard start != oldValue else { return }
            updateShown()
        }
    }
    var filter = VideoTimelineFilter() {
        didSet {
            guard filter != oldValue else { return }
            updateShown()
        }
    }
    /// The pages loaded per start.
    private(set) var listings: [ArchiveMonthKey?: ArchiveListing<Video>] = [:]
    /// Each listing's videos as cards, built once per page read.
    private var loadedCards: [ArchiveMonthKey?: [VideoCard]] = [:]
    /// The last failure reading a first page, per start.
    private(set) var failures: [ArchiveMonthKey?: any Error] = [:]
    /// The last failure reading a later page, per start.
    private(set) var moreFailures: [ArchiveMonthKey?: any Error] = [:]
    private(set) var loadingStarts: Set<ArchiveMonthKey?> = []
    /// Starts whose listing is the copy read from the cache when the model
    /// was created, which the first `loadIfNeeded()` reads again. Their copy
    /// is not called a fallback until that read says so.
    private(set) var launchCopies: Set<ArchiveMonthKey?> = []
    private(set) var loadingMoreStarts: Set<ArchiveMonthKey?> = []
    /// Starts read before the latest data revision, read again when shown.
    private(set) var staleStarts: Set<ArchiveMonthKey?> = []
    /// Counts the reads of a next page that have ended, whatever their
    /// result. A `loadMore()` that found another running and did nothing can
    /// be tried again when this changes.
    private(set) var finishedMoreReads = 0

    @ObservationIgnored private var inFlight: [ArchiveMonthKey?: Task<Void, Never>] = [:]
    @ObservationIgnored private var indexInFlight: Task<Void, Never>?
    @ObservationIgnored private var generation = 0

    private let loadMonths: MonthsLoader
    private let loadPage: PageLoader

    /// - Parameter cachedFirstPage: The newest page as cached on this
    ///   device, read before the model is created, to show on the first
    ///   frame.
    init(
        months: @escaping MonthsLoader, page: @escaping PageLoader, cachedFirstPage: ArchivePage<Video>? = nil
    ) {
        loadMonths = months
        loadPage = page
        if let cachedFirstPage {
            generation += 1
            store(ArchiveListing(firstPage: cachedFirstPage, generation: generation), for: nil)
            launchCopies.insert(nil)
        }
    }

    /// The pages loaded for the timeline on screen.
    var listing: ArchiveListing<Video>? { listings[start] }

    /// Every video loaded for the timeline on screen, whatever the filter.
    var loadedCount: Int { listing?.items.count ?? 0 }

    /// The loaded videos the filter shows, in the timeline's order. Kept
    /// with `sections` for the timeline on screen and rebuilt only when its
    /// pages, start or filter change, not on every look while the list
    /// scrolls.
    private(set) var cards: [VideoCard] = []

    /// The shown videos by Japan month, after the videos on air.
    private(set) var sections: [VideoTimelineSection] = []

    /// Whether the first page of the timeline on screen is loading.
    var isLoading: Bool { loadingStarts.contains(start) }

    /// Whether a later page of the timeline on screen is loading.
    var isLoadingMore: Bool { loadingMoreStarts.contains(start) }

    /// Whether another page of the timeline on screen can be loaded.
    var canLoadMore: Bool { listing?.hasNext == true }

    /// The last failure reading a later page of the timeline on screen.
    var moreFailure: (any Error)? { moreFailures[start] }

    /// Why the timeline on screen is not a fresh read, or `nil` when it is.
    var notice: ArchiveNotice? {
        if failures[start] != nil {
            return listing == nil ? .loadFailed : .updateFailed
        }
        guard let listing, listing.isFromCache, launchCopies.contains(start) == false else { return nil }
        return .saved(fetchedAt: listing.fetchedAt)
    }

    /// Loads the month index and the timeline on screen unless they are
    /// loaded and current, then reads on until the filter shows enough
    /// videos.
    func loadIfNeeded() async {
        let start = start
        async let months: Void = readIndex(onlyIfMissing: true)
        if listings[start] == nil || launchCopies.contains(start) || staleStarts.contains(start) {
            await read(start)
        }
        await months
        await fill()
    }

    /// Reads the month index and the loaded pages of the timeline on screen
    /// again, for pull to refresh and retry.
    func refresh() async {
        let start = start
        async let months: Void = readIndex()
        await read(start)
        await months
    }

    /// Takes in a new data revision of the service, such as the dashboard's:
    /// marks every start read at another revision out of date, and reads the
    /// month index and the loaded pages of the timeline on screen again.
    /// What is on screen stays until those reads return.
    ///
    /// - Parameter revision: The new revision, or `nil` when it is unknown
    ///   and every start is out of date.
    func reloadAfterChange(revision: Int? = nil) async {
        for (start, listing) in listings where revision == nil || listing.revision != revision {
            staleStarts.insert(start)
        }
        let start = start
        async let months: Void = readIndex()
        // A read that is running may have started before the change.
        if let running = inFlight[start] {
            await running.value
        }
        if listings[start] != nil, staleStarts.contains(start) {
            await read(start)
        }
        await months
    }

    /// Takes in that the app reached the service again, such as with a
    /// dashboard read that succeeded: reads the timeline on screen again when
    /// its last read failed or came from the cache, its next page when that
    /// read failed, and the month index when it has not loaded. A timeline
    /// that is current is not read.
    func reloadAfterReconnect() async {
        let start = start
        async let months: Void = readIndex(onlyIfMissing: true)
        if notice != nil {
            await read(start)
        }
        // The list's last row reads a next page only as it comes on screen
        // or the videos change, so a failed one waits on screen until now.
        if moreFailure != nil {
            await loadMore()
        }
        await months
    }

    /// Reads further pages while the filter shows fewer than
    /// `minimumShown` videos, until the timeline ends, a read fails or the
    /// task is cancelled.
    func fill() async {
        while Task.isCancelled == false, cards.count < Self.minimumShown, canLoadMore, moreFailure == nil {
            let page = listing?.page
            await loadMore()
            // Another read is running, or this one was cancelled: leave the
            // rest to it and to the list.
            guard listing?.page != page else { return }
        }
    }

    /// Reads the next page of the timeline on screen and appends it. While
    /// the loaded pages are being read again, it waits for that read and
    /// goes on from its pages.
    func loadMore() async {
        let start = start
        guard listings[start]?.hasNext == true, loadingMoreStarts.contains(start) == false else { return }
        loadingMoreStarts.insert(start)
        defer {
            loadingMoreStarts.remove(start)
            finishedMoreReads += 1
        }
        if let running = inFlight[start] {
            await running.value
        }
        guard let listing = listings[start], listing.hasNext else { return }
        do {
            let page = try await loadPage(VideoTimelineQuery(start: start, page: listing.page + 1))
            guard var current = listings[start], current.generation == listing.generation else { return }
            current.append(page, id: \.id)
            store(current, for: start)
            moreFailures[start] = nil
        } catch is CancellationError {
            return
        } catch APIError.cancelled {
            return
        } catch {
            moreFailures[start] = error
        }
    }

    private func store(_ listing: ArchiveListing<Video>, for start: ArchiveMonthKey?) {
        listings[start] = listing
        loadedCards[start] = listing.items.map(VideoCard.init(video:))
        if start == self.start {
            updateShown()
        }
        // A newer revision outdates the starts read before it.
        guard let revision = listing.revision else { return }
        for (other, earlier) in listings where other != start {
            if let earlierRevision = earlier.revision, earlierRevision < revision {
                staleStarts.insert(other)
            }
        }
    }

    /// Rebuilds the cards and sections of the timeline on screen.
    private func updateShown() {
        cards = (loadedCards[start] ?? []).compactMap(filter.apply)
        // Only the newest timeline reaches the present, so only it leads
        // with the videos on air.
        sections = VideoTimelineSection.grouping(cards, liftsOnAir: start == nil)
    }

    private func readIndex(onlyIfMissing: Bool = false) async {
        if onlyIfMissing, index != nil { return }
        if let running = indexInFlight {
            await running.value
            return
        }
        let request = Task { await performIndexRead() }
        indexInFlight = request
        await request.value
        indexInFlight = nil
    }

    private func performIndexRead() async {
        do {
            index = try await loadMonths()
        } catch {
            // The menu waits for an index; the timeline does not need one.
        }
    }

    /// Reads the loaded pages of a start again, or its first page when none
    /// is loaded. A read that starts while another of the same start runs
    /// waits for that one instead of sending its own.
    private func read(_ start: ArchiveMonthKey?) async {
        if let running = inFlight[start] {
            await running.value
            return
        }
        let request = Task { await performRead(start) }
        inFlight[start] = request
        loadingStarts.insert(start)
        await request.value
        inFlight[start] = nil
        loadingStarts.remove(start)
    }

    private func performRead(_ start: ArchiveMonthKey?) async {
        // As many pages as are loaded, so the list keeps its length and the
        // videos on screen stay.
        let pageCount = listings[start]?.page ?? 1
        do {
            var listing = ArchiveListing(
                firstPage: try await loadPage(VideoTimelineQuery(start: start, page: 1)), generation: 0)
            var next = 2
            while next <= pageCount, listing.hasNext {
                listing.append(try await loadPage(VideoTimelineQuery(start: start, page: next)), id: \.id)
                next += 1
            }
            generation += 1
            listing.generation = generation
            store(listing, for: start)
            failures[start] = nil
            moreFailures[start] = nil
            staleStarts.remove(start)
        } catch is CancellationError {
            return
        } catch APIError.cancelled {
            return
        } catch {
            failures[start] = error
        }
        launchCopies.remove(start)
    }
}
