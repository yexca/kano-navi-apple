import Foundation
import KanoNaviCore
import Observation

/// The post timeline's state: every item of one kind (posts, replies,
/// reposts or all of them) newest first, from the newest or from the last
/// day of a chosen month, for every account or one, paged as the list
/// scrolls. Each kind has its own month index.
///
/// Pages are offsets into the list, so a post added or removed moves the
/// posts after it from one page to the next. A page is appended without the
/// posts already listed. When a page was read at another data revision than
/// the first, or the service reports a new revision, the pages loaded for the
/// timeline on screen are read again from the first and replace its listing
/// at once; until then the listing stays as it is. A timeline stays out of
/// date after a read that started before the change, or that came from the
/// cache, so it is read again.
///
/// A failed read keeps what was loaded before and records the failure beside
/// it, so a screen shows both. A read the service could not answer may come
/// from the cache on this device; the listing says so and when it was read.
@Observable
final class PostTimelineModel {
    /// Reads one kind's month index, usually `/api/posts/months` with the
    /// cache fallback.
    typealias MonthsLoader = @Sendable (PostArchiveKind) async throws -> ArchiveMonthIndex
    /// Reads one page of a timeline.
    typealias PageLoader = @Sendable (PostTimelineQuery) async throws -> ArchivePage<PostTimelineEntry>

    /// The items a timeline should show before `fill()` stops reading
    /// further pages; the list reads more as it scrolls.
    static let minimumShown = 10
    /// How often the loaded pages are read in a row while the data keeps
    /// changing under the reads, before the last result is shown anyway.
    static let maximumReads = 3

    /// The month index per kind, for the month picker.
    private(set) var indexes: [PostArchiveKind: ArchiveMonthIndex] = [:]
    /// What the timeline on screen lists.
    var kind: PostArchiveKind = .post
    /// The month the timeline on screen starts at, or `nil` for the newest
    /// post. Its first page loads with `loadIfNeeded()`.
    var start: ArchiveMonthKey?
    /// The account the timeline on screen lists, or `nil` for every post.
    var account: String?
    /// The dashboard's avatars, for the accounts a page names no avatar for.
    var avatarFallback = PostAvatarFallback() {
        didSet {
            guard avatarFallback != oldValue else { return }
            for (key, listing) in listings {
                setItems(items(of: listing.items), for: key)
            }
        }
    }
    /// The pages loaded per timeline.
    private(set) var listings: [PostTimelineKey: ArchiveListing<PostTimelineEntry>] = [:]
    /// Each listing's items as cards, built once per read.
    private var loadedItems: [PostTimelineKey: [PostTimelineItem]] = [:]
    /// Each listing's blocks by Japan month, grouped once per read rather
    /// than on every look while the list scrolls.
    private var loadedSections: [PostTimelineKey: [PostTimelineSection]] = [:]
    /// The last failure reading the first pages, per timeline.
    private(set) var failures: [PostTimelineKey: any Error] = [:]
    /// The last failure reading a later page, per timeline.
    private(set) var moreFailures: [PostTimelineKey: any Error] = [:]
    private(set) var loadingKeys: Set<PostTimelineKey> = []
    private(set) var loadingMoreKeys: Set<PostTimelineKey> = []
    /// Timelines whose listing is the copy read from the cache when the model
    /// was created, which the first `loadIfNeeded()` reads again. Their copy
    /// is not called a fallback until that read says so.
    private(set) var launchCopies: Set<PostTimelineKey> = []
    /// Timelines read before the latest data revision or served from the
    /// cache, read again when shown.
    private(set) var staleKeys: Set<PostTimelineKey> = []
    /// Counts the reads of a next page that have ended, whatever their
    /// result. A `loadMore()` that found another running and did nothing can
    /// be tried again when this changes.
    private(set) var finishedMoreReads = 0
    /// The items per lowercase account each kind and start's latest first
    /// page counted over the whole timeline, whatever the account, keyed by
    /// the timeline of every account.
    private var pageCounts: [PostTimelineKey: [String: Int]] = [:]

    @ObservationIgnored private var inFlight: [PostTimelineKey: Task<Void, Never>] = [:]
    @ObservationIgnored private var indexesInFlight: [PostArchiveKind: Task<Void, Never>] = [:]
    @ObservationIgnored private var generation = 0
    /// Reads of the loaded pages are numbered in the order they start, so a
    /// read is known to have started before or after a change.
    @ObservationIgnored private var lastRead = 0
    /// The last read started before the service last changed.
    @ObservationIgnored private var lastReadBeforeChange = 0

    private let loadMonths: MonthsLoader
    private let loadPage: PageLoader

    /// - Parameter cachedFirstPage: The newest page of posts of every account
    ///   as cached on this device, read before the model is created, to show
    ///   on the first frame.
    init(
        months: @escaping MonthsLoader, page: @escaping PageLoader,
        cachedFirstPage: ArchivePage<PostTimelineEntry>? = nil
    ) {
        loadMonths = months
        loadPage = page
        if let cachedFirstPage {
            let key = PostTimelineKey()
            generation += 1
            store(ArchiveListing(firstPage: cachedFirstPage, generation: generation), for: key)
            pageCounts[key] = cachedFirstPage.counts
            launchCopies.insert(key)
        }
    }

    /// The timeline on screen.
    var key: PostTimelineKey { PostTimelineKey(kind: kind, start: start, account: account) }

    /// The month index of the kind on screen, or `nil` before it has loaded.
    var index: ArchiveMonthIndex? { indexes[kind] }

    /// The accounts the filter offers, from any kind's index: the index
    /// lists the same accounts for every kind, so the filter keeps them
    /// while another kind's index loads.
    var accountIndex: ArchiveMonthIndex? { indexes[kind] ?? indexes.values.first }

    /// The pages loaded for the timeline on screen.
    var listing: ArchiveListing<PostTimelineEntry>? { listings[key] }

    /// The loaded items of the timeline on screen, in the timeline's order.
    var items: [PostTimelineItem] { loadedItems[key] ?? [] }

    /// The loaded items' blocks by Japan month.
    var sections: [PostTimelineSection] { loadedSections[key] ?? [] }

    /// Whether the pages of the timeline on screen are being read.
    var isLoading: Bool { loadingKeys.contains(key) }

    /// Whether a later page of the timeline on screen is loading.
    var isLoadingMore: Bool { loadingMoreKeys.contains(key) }

    /// Whether another page of the timeline on screen can be loaded.
    var canLoadMore: Bool { listing?.hasNext == true }

    /// The last failure reading a later page of the timeline on screen.
    var moreFailure: (any Error)? { moreFailures[key] }

    /// The items per lowercase account in the timeline of the kind and start
    /// on screen, or empty before a page of it has loaded.
    var counts: [String: Int] { pageCounts[key.everyAccount] ?? [:] }

    /// Every item in the timeline of the kind and start on screen, or `nil`
    /// before a page of it has loaded.
    var allCount: Int? {
        if let all = listings[key.everyAccount] {
            return all.total
        }
        return pageCounts[key.everyAccount].map { $0.values.reduce(0, +) }
    }

    /// Why the timeline on screen is not a fresh read, or `nil` when it is.
    var notice: ArchiveNotice? {
        if failures[key] != nil {
            return listing == nil ? .loadFailed : .updateFailed
        }
        guard let listing, listing.isFromCache, launchCopies.contains(key) == false else { return nil }
        return .saved(fetchedAt: listing.fetchedAt)
    }

    /// Loads the kind's month index and the timeline on screen unless they
    /// are loaded and current, then reads on until it shows enough items.
    func loadIfNeeded() async {
        let key = key
        async let months: Void = readIndex(onlyIfMissing: true)
        if listings[key] == nil || launchCopies.contains(key) || staleKeys.contains(key) {
            await read(key)
        }
        await months
        await fill()
    }

    /// Reads the month index and the loaded pages of the timeline on screen
    /// again, for pull to refresh and retry.
    func refresh() async {
        let key = key
        async let months: Void = readIndex()
        await read(key)
        await months
    }

    /// Takes in a new data revision of the service, such as the dashboard's:
    /// marks every timeline read at another revision out of date, and reads
    /// the month index and the loaded pages of the timeline on screen again.
    /// What is on screen stays until those reads return.
    ///
    /// - Parameter revision: The new revision, or `nil` when it is unknown
    ///   and every timeline is out of date.
    func reloadAfterChange(revision: Int? = nil) async {
        lastReadBeforeChange = lastRead
        for (key, listing) in listings where revision == nil || listing.revision != revision {
            staleKeys.insert(key)
        }
        let key = key
        async let months: Void = readIndex()
        // A read that is running may have started before the change; it
        // leaves the timeline out of date.
        if let running = inFlight[key] {
            await running.value
        }
        if listings[key] != nil, staleKeys.contains(key) {
            await read(key)
        }
        await months
    }

    /// Takes in that the app reached the service again, such as with a
    /// dashboard read that succeeded: reads the timeline on screen again when
    /// its last read failed or came from the cache, its next page when that
    /// read failed, and the month index when it has not loaded. A timeline
    /// that is current is not read.
    func reloadAfterReconnect() async {
        let key = key
        async let months: Void = readIndex(onlyIfMissing: true)
        if notice != nil {
            await read(key)
        }
        // The list's last row reads a next page only as it comes on screen
        // or the posts change, so a failed one waits on screen until now.
        if moreFailure != nil {
            await loadMore()
        }
        await months
    }

    /// Reads further pages while the timeline shows fewer than
    /// `minimumShown` items, until it ends, a read fails or the task is
    /// cancelled.
    func fill() async {
        while Task.isCancelled == false, items.count < Self.minimumShown, canLoadMore, moreFailure == nil {
            let page = listing?.page
            await loadMore()
            // Another read is running, or this one was cancelled: leave the
            // rest to it and to the list.
            guard listing?.page != page else { return }
        }
    }

    /// Reads the next page of the timeline on screen and appends it without
    /// the items already listed. When the page was read at another revision
    /// than the first, the loaded pages are read again.
    func loadMore() async {
        let key = key
        guard listings[key]?.hasNext == true, loadingMoreKeys.contains(key) == false else { return }
        loadingMoreKeys.insert(key)
        defer {
            loadingMoreKeys.remove(key)
            finishedMoreReads += 1
        }
        // A read of the loaded pages replaces the listing; go on from it.
        if let running = inFlight[key] {
            await running.value
        }
        for _ in 0..<Self.maximumReads {
            guard let listing = listings[key], listing.hasNext else { return }
            do {
                let page = try await loadPage(key.page(listing.page + 1))
                guard var current = listings[key] else { return }
                // The pages were read again meanwhile: read the page after
                // theirs instead.
                guard current.generation == listing.generation else { continue }
                current.append(page, id: \.id)
                store(current, for: key)
                moreFailures[key] = nil
                if current.isMixed {
                    await read(key)
                }
                return
            } catch is CancellationError {
                return
            } catch APIError.cancelled {
                return
            } catch {
                moreFailures[key] = error
                return
            }
        }
    }

    private func store(_ listing: ArchiveListing<PostTimelineEntry>, for key: PostTimelineKey) {
        listings[key] = listing
        setItems(items(of: listing.items), for: key)
        // A newer revision outdates the timelines read before it.
        guard let revision = listing.revision else { return }
        for (other, earlier) in listings where other != key {
            if let earlierRevision = earlier.revision, earlierRevision < revision {
                staleKeys.insert(other)
            }
        }
    }

    private func setItems(_ items: [PostTimelineItem], for key: PostTimelineKey) {
        loadedItems[key] = items
        loadedSections[key] = PostTimelineSection.grouping(PostTimelineBlock.blocks(of: items))
    }

    private func items(of entries: [PostTimelineEntry]) -> [PostTimelineItem] {
        entries.map { entry in
            switch entry.item {
            case .post(let post):
                // The page's avatars win over the dashboard's for its accounts.
                let avatars = (avatarFallback.accountAvatars ?? [:]).merging(entry.accountAvatars) { $1 }
                return .post(
                    PostCard(
                        post: post, accountAvatars: avatars, profileAvatarURL: avatarFallback.profileAvatarURL
                    ))
            case .repost(let repost):
                return .repost(PostRepostCard(repost: repost))
            }
        }
    }

    /// Reads the month index of the kind on screen.
    private func readIndex(onlyIfMissing: Bool = false) async {
        let kind = kind
        if onlyIfMissing, indexes[kind] != nil { return }
        if let running = indexesInFlight[kind] {
            await running.value
            return
        }
        let request = Task { await performIndexRead(kind) }
        indexesInFlight[kind] = request
        await request.value
        indexesInFlight[kind] = nil
    }

    private func performIndexRead(_ kind: PostArchiveKind) async {
        do {
            indexes[kind] = try await loadMonths(kind)
        } catch {
            // The picker waits for an index; the timeline does not need one.
        }
    }

    /// Reads the timeline's loaded pages again, or its first page when none
    /// is loaded. A read that starts while another of the same timeline runs
    /// waits for that one instead of sending its own.
    private func read(_ key: PostTimelineKey) async {
        if let running = inFlight[key] {
            await running.value
            return
        }
        lastRead += 1
        let number = lastRead
        let request = Task {
            await performRead(key, number: number)
            // Cleared before any caller resumes, so one that finds the
            // timeline still out of date starts a read of its own.
            inFlight[key] = nil
            loadingKeys.remove(key)
        }
        inFlight[key] = request
        loadingKeys.insert(key)
        await request.value
    }

    /// Reads the loaded pages and shows them. The timeline stays out of date
    /// when read `number` started before the service last changed or came
    /// from the cache.
    private func performRead(_ key: PostTimelineKey, number: Int) async {
        // As many pages as are loaded, so the list keeps its length and the
        // items on screen stay.
        let pageCount = listings[key]?.page ?? 1
        do {
            var result = try await readPages(key, through: pageCount)
            var reads = 1
            while result.listing.isMixed, reads < Self.maximumReads {
                result = try await readPages(key, through: pageCount)
                reads += 1
            }
            generation += 1
            result.listing.generation = generation
            store(result.listing, for: key)
            pageCounts[key.everyAccount] = result.counts
            failures[key] = nil
            moreFailures[key] = nil
            if number <= lastReadBeforeChange || result.listing.isFromCache {
                staleKeys.insert(key)
            } else {
                staleKeys.remove(key)
            }
        } catch is CancellationError {
            return
        } catch APIError.cancelled {
            return
        } catch {
            failures[key] = error
        }
        launchCopies.remove(key)
    }

    /// Reads pages 1 through `pageCount`, or until the timeline ends, into
    /// one listing, with the first page's account counts.
    private func readPages(_ key: PostTimelineKey, through pageCount: Int) async throws -> (
        listing: ArchiveListing<PostTimelineEntry>, counts: [String: Int]
    ) {
        let first = try await loadPage(key.page(1))
        var listing = ArchiveListing(firstPage: first, generation: 0)
        var next = 2
        while next <= pageCount, listing.hasNext {
            listing.append(try await loadPage(key.page(next)), id: \.id)
            next += 1
        }
        return (listing, first.counts)
    }
}
