import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// A read held at a gate would hang a regressed test; the limit ends it.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct VideoTimelineModelTests {
    private typealias F = ArchiveFixtures

    @Test func firstLoadReadsTheNewestVideosAndTheMonthIndex() async throws {
        let stub = StubVideoTimelineLoader(
            months: [.success(F.index())], pages: [Self.query(): [.success(try Self.page(["N1", "O1"]))]])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.start == nil)
        #expect(model.index?.keys == [F.november, F.october])
        #expect(model.cards.map(\.id) == ["N1", "O1"])
        #expect(model.sections.map(\.id) == ["2026-11", "2026-10"])
        #expect(model.notice == nil)
        #expect(await stub.pageRequests == [Self.query()])
    }

    @Test func timelineDoesNotWaitForTheMonthIndex() async throws {
        let stub = StubVideoTimelineLoader(
            months: [.failure(.offline)], pages: [Self.query(): [.success(try Self.page(["N1"]))]])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.index == nil)
        #expect(model.cards.map(\.id) == ["N1"])
        #expect(model.notice == nil)
    }

    @Test func laterPagesAppendWithoutRepeatingVideos() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(["N1", "N2"], hasNext: true))],
                Self.query(page: 2): [.success(try Self.page(["N2", "O1"], page: 2))],
            ])
        let model = model(stub)

        // Two videos are too few, so the first load reads on.
        await model.loadIfNeeded()

        #expect(model.cards.map(\.id) == ["N1", "N2", "O1"])
        #expect(model.canLoadMore == false)
        await model.loadMore()
        #expect(await stub.pageRequests.count == 2)
    }

    @Test func fillReadsOnUntilTheFilterShowsEnoughVideos() async throws {
        let many = (1...VideoTimelineModel.minimumShown).map { "B\($0)" }
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(["N1", "N2"], hasNext: true))],
                Self.query(page: 2): [
                    .success(try Self.page(many, page: 2, source: "bilibili", hasNext: true))
                ],
                Self.query(page: 3): [.success(try Self.page(["O1"], page: 3))],
            ])
        let model = model(stub)
        model.filter = VideoTimelineFilter(platform: .bilibili)

        await model.loadIfNeeded()

        #expect(model.cards.map(\.id) == many)
        #expect(model.canLoadMore)
        #expect(await stub.pageRequests == [Self.query(), Self.query(page: 2)])
    }

    @Test func fillStopsAtTheEndOfTheTimeline() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(["N1"], hasNext: true))],
                Self.query(page: 2): [.success(try Self.page(["O1"], page: 2))],
            ])
        let model = model(stub)
        model.filter = VideoTimelineFilter(kind: .shorts)

        await model.loadIfNeeded()

        #expect(model.cards.isEmpty)
        #expect(model.loadedCount == 2)
        #expect(model.canLoadMore == false)
        #expect(await stub.pageRequests.count == 2)
    }

    @Test func fillStopsAtAFailedPageAndKeepsTheVideos() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(["N1"], hasNext: true))],
                Self.query(page: 2): [.failure(.offline)],
            ])
        let model = model(stub)
        model.filter = VideoTimelineFilter(kind: .shorts)

        await model.loadIfNeeded()

        #expect(model.moreFailure != nil)
        #expect(model.loadedCount == 1)
        #expect(model.canLoadMore)
        #expect(await stub.pageRequests.count == 2)
    }

    @Test func choosingAFilterLaterReadsOnForIt() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(["N1"], hasNext: true))],
                Self.query(page: 2): [.success(try Self.page(["S1"], page: 2, formCode: "short"))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        // Without a filter one video is too few as well; it read on.
        #expect(model.loadedCount == 2)

        model.filter = VideoTimelineFilter(kind: .shorts)
        await model.fill()

        #expect(model.cards.map(\.id) == ["S1"])
        #expect(model.sections.first?.cards.first?.shownFormCode == .short)
    }

    @Test func monthJumpReadsFromThatMonthsLastDay() async throws {
        let stub = StubVideoTimelineLoader(
            months: [.success(F.index())],
            pages: [
                Self.query(): [.success(try Self.page(["N1"]))],
                Self.query(F.october): [.success(try Self.page(["O1"]))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        model.start = F.october
        await model.loadIfNeeded()

        #expect(model.cards.map(\.id) == ["O1"])
        let request = VideoTimelineSource.request(for: Self.query(F.october))
        #expect(request.until == JapanDate(year: 2026, month: 10, day: 31))

        model.start = nil
        await model.loadIfNeeded()

        #expect(model.cards.map(\.id) == ["N1"])
        #expect(await stub.pageRequests == [Self.query(), Self.query(F.october)])
    }

    @Test func newestRequestIsTheWholeTimeline() throws {
        let request = VideoTimelineSource.request(for: Self.query(page: 3))

        try request.validate()
        #expect(request.from == nil)
        #expect(request.to == nil)
        #expect(request.until == nil)
        #expect(request.page == 3)
        #expect(request.pageSize == VideoTimelineSource.pageSize)
        #expect(request.queryItems.map(\.name) == ["page", "pageSize"])
    }

    @Test func failedFirstLoadSaysSoWithNothingOnScreen() async {
        let stub = StubVideoTimelineLoader(pages: [Self.query(): [.failure(.offline)]])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.listing == nil)
        #expect(model.notice == .loadFailed)
    }

    @Test func failedRefreshKeepsTheVideosOnScreen() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [Self.query(): [.success(try Self.page(["N1"])), .failure(.offline)]])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.refresh()

        #expect(model.cards.map(\.id) == ["N1"])
        #expect(model.notice == .updateFailed)
    }

    // MARK: - Reaching the service again

    @Test func aFailedReadIsReadAgainOnceTheServiceIsReached() async throws {
        let stub = StubVideoTimelineLoader(
            // The first load and the refresh cannot read the month index.
            months: [.failure(.offline), .failure(.offline), .success(F.index())],
            pages: [
                Self.query(): [
                    .success(try Self.page(["N1"])), .failure(.offline),
                    .success(try Self.page(["N0", "N1"])),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await model.refresh()
        #expect(model.notice == .updateFailed)
        #expect(model.index == nil)

        await model.reloadAfterReconnect()

        #expect(model.cards.map(\.id) == ["N0", "N1"])
        #expect(model.notice == nil)
        #expect(model.index?.keys == [F.november, F.october])
    }

    @Test func aSavedCopyIsReadAgainOnceTheServiceIsReached() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [
                    .success(try Self.page(["N1"], isFromCache: true)),
                    .success(try Self.page(["N0", "N1"])),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        #expect(model.notice == .saved(fetchedAt: F.cachedAt))

        await model.reloadAfterReconnect()

        #expect(model.cards.map(\.id) == ["N0", "N1"])
        #expect(model.notice == nil)
    }

    @Test func aCurrentTimelineIsNotReadAgainWhenTheServiceIsReached() async throws {
        let stub = StubVideoTimelineLoader(
            months: [.success(F.index())], pages: [Self.query(): [.success(try Self.page(["N1"]))]])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.reloadAfterReconnect()

        #expect(await stub.pageRequests == [Self.query()])
        #expect(await stub.monthRequests == 1)
    }

    @Test func aFailedNextPageIsReadAgainOnceTheServiceIsReached() async throws {
        let stub = StubVideoTimelineLoader(
            months: [.success(F.index())],
            pages: [
                Self.query(): [.success(try Self.page(Self.ids(12), hasNext: true))],
                Self.query(page: 2): [.failure(.offline), .success(try Self.page(["O1"], page: 2))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await model.loadMore()
        #expect(model.moreFailure != nil)

        await model.reloadAfterReconnect()

        #expect(model.moreFailure == nil)
        #expect(model.cards.map(\.id) == Self.ids(12) + ["O1"])
        #expect(await stub.pageRequests == [Self.query(), Self.query(page: 2), Self.query(page: 2)])
    }

    @Test func aNextPageNotYetAskedForIsNotReadWhenTheServiceIsReached() async throws {
        let stub = StubVideoTimelineLoader(
            months: [.success(F.index())],
            pages: [Self.query(): [.success(try Self.page(Self.ids(12), hasNext: true))]])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.reloadAfterReconnect()

        // The list reads the next page when its end comes on screen.
        #expect(await stub.pageRequests == [Self.query()])
    }

    @Test func cachedPageSaysWhenItWasRead() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [Self.query(): [.success(try Self.page(["N1"], isFromCache: true))]])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.notice == .saved(fetchedAt: F.cachedAt))
    }

    @Test func cachedNewestPageIsThereBeforeTheFirstRead() async throws {
        let stub = StubVideoTimelineLoader(pages: [Self.query(): [.success(try Self.page(["N0", "N1"]))]])
        let model = VideoTimelineModel(
            months: { try await stub.months() }, page: { query in try await stub.page(query) },
            cachedFirstPage: try Self.page(["N1"], isFromCache: true))

        #expect(model.cards.map(\.id) == ["N1"])
        #expect(model.notice == nil)

        await model.loadIfNeeded()

        #expect(await stub.pageRequests == [Self.query()])
        #expect(model.cards.map(\.id) == ["N0", "N1"])
        #expect(model.notice == nil)
    }

    @Test func cachedNewestPageIsCalledTheSavedCopyOnlyWhenTheReadFallsBack() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [Self.query(): [.success(try Self.page(["N1"], isFromCache: true))]])
        let model = VideoTimelineModel(
            months: { try await stub.months() }, page: { query in try await stub.page(query) },
            cachedFirstPage: try Self.page(["N1"], isFromCache: true))

        #expect(model.notice == nil)

        await model.loadIfNeeded()

        #expect(model.notice == .saved(fetchedAt: F.cachedAt))
    }

    @Test func refreshStartsAgainFromTheFirstPage() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [
                    .success(try Self.page(["N1"], hasNext: true)), .success(try Self.page(["N0", "N1"])),
                ],
                Self.query(page: 2): [.success(try Self.page(["O1"], page: 2))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        #expect(model.cards.map(\.id) == ["N1", "O1"])

        await model.refresh()

        #expect(model.cards.map(\.id) == ["N0", "N1"])
        #expect(model.canLoadMore == false)
        #expect(model.notice == nil)
    }

    @Test func aReadThatStartsWhileTheSameReadRunsWaitsForIt() async throws {
        let gate = TestGate()
        let stub = StubVideoTimelineLoader(pages: [Self.query(): [.success(try Self.page(["N1"]))]])
        await stub.hold(Self.query(), until: gate)
        let model = model(stub)

        async let first: Void = model.loadIfNeeded()
        async let second: Void = model.refresh()
        await gate.open()
        _ = await (first, second)

        #expect(model.cards.map(\.id) == ["N1"])
        #expect(await stub.pageRequests == [Self.query()])
    }

    @Test func aNewRevisionReadsTheVideosAgainAndEndsTheStreamOnAir() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [
                    .success(try Self.page(["N1", "N2"], phase: "live")),
                    .success(try Self.page(["N1", "N2"], revision: 2)),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        #expect(model.sections.map(\.id) == ["on-air"])

        await model.reloadAfterChange(revision: 2)

        #expect(model.sections.map(\.id) == ["2026-11"])
        #expect(model.cards.allSatisfy { $0.status == nil })
        #expect(model.notice == nil)
    }

    @Test func aFailedReadAfterANewRevisionKeepsTheVideosAndSaysSo() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(["N1", "N2"], phase: "live")), .failure(.offline)]
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.reloadAfterChange(revision: 2)

        #expect(model.cards.map(\.id) == ["N1", "N2"])
        #expect(model.sections.map(\.id) == ["on-air"])
        #expect(model.notice == .updateFailed)
    }

    @Test func aNewRevisionReadsEveryLoadedPageOfTheMonthOnScreen() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(F.october): [
                    .success(try Self.page(["O1", "O2"], hasNext: true)),
                    .success(try Self.page(["O0", "O1"], hasNext: true, revision: 2)),
                ],
                Self.query(F.october, page: 2): [
                    .success(try Self.page(["O3"], page: 2)),
                    .success(try Self.page(["O2", "O3"], page: 2, revision: 2)),
                ],
            ])
        let model = model(stub)
        model.start = F.october
        await model.loadIfNeeded()
        #expect(model.listing?.page == 2)
        await stub.clearRequests()

        await model.reloadAfterChange(revision: 2)

        #expect(model.start == F.october)
        #expect(model.cards.map(\.id) == ["O0", "O1", "O2", "O3"])
        #expect(await stub.pageRequests == [Self.query(F.october), Self.query(F.october, page: 2)])
    }

    @Test func theRevisionOnScreenIsNotReadAgain() async throws {
        let stub = StubVideoTimelineLoader(pages: [Self.query(): [.success(try Self.page(Self.ids(12)))]])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.clearRequests()

        await model.reloadAfterChange(revision: 1)

        #expect(await stub.pageRequests.isEmpty)
    }

    @Test func aNewRevisionOutdatesTheOtherMonths() async throws {
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [
                    .success(try Self.page(Self.ids(12))), .success(try Self.page(Self.ids(12), revision: 2)),
                ],
                Self.query(F.october): [
                    .success(try Self.page(["O1"])), .success(try Self.page(["O0", "O1"], revision: 2)),
                ],
            ])
        let model = model(stub)
        model.start = F.october
        await model.loadIfNeeded()
        model.start = nil
        await model.loadIfNeeded()

        await model.reloadAfterChange(revision: 2)
        model.start = F.october
        await model.loadIfNeeded()

        #expect(model.cards.map(\.id) == ["O0", "O1"])
    }

    @Test func theVideosStayUntilTheReadAfterANewRevisionReturns() async throws {
        let gate = TestGate()
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [
                    .success(try Self.page(["N1"], phase: "live")),
                    .success(try Self.page(["N1"], revision: 2)),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.hold(Self.query(), until: gate)

        async let reload: Void = model.reloadAfterChange(revision: 2)
        // A failed wait still opens the gate below, or the read the
        // `async let` holds would never end.
        #expect(await Eventually.wait { await stub.pageRequests.count >= 2 })

        #expect(model.sections.map(\.id) == ["on-air"])
        await gate.open()
        await reload
        #expect(model.sections.map(\.id) == ["2026-11"])
    }

    @Test func aNextPageAskedForDuringAReadOfTheLoadedPagesIsReadAfterIt() async throws {
        let gate = TestGate()
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(Self.ids(12), hasNext: true))],
                Self.query(page: 2): [.success(try Self.page(["O1"], page: 2))],
            ])
        await stub.hold(Self.query(), until: gate)
        let model = VideoTimelineModel(
            months: { try await stub.months() }, page: { query in try await stub.page(query) },
            cachedFirstPage: try Self.page(Self.ids(12), hasNext: true, isFromCache: true))

        async let load: Void = model.loadIfNeeded()
        // A failed wait still opens the gate below, or the read the
        // `async let` holds would never end.
        #expect(await Eventually.wait { await stub.pageRequests.isEmpty == false })
        // As the row at the end of the list does, while the first page is
        // read again.
        let more = Task.immediate { await model.loadMore() }
        await gate.open()
        await load
        await more.value

        #expect(model.cards.map(\.id) == Self.ids(12) + ["O1"])
        #expect(await stub.pageRequests == [Self.query(), Self.query(page: 2)])
    }

    @Test func aNextPageThatAddsNoVideosStillEndsARead() async throws {
        let gate = TestGate()
        let stub = StubVideoTimelineLoader(
            pages: [
                Self.query(): [.success(try Self.page(Self.ids(12), hasNext: true))],
                // A video added since page 1 pushed N12 onto page 2.
                Self.query(page: 2): [.success(try Self.page(["N12"], page: 2, hasNext: true))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.hold(Self.query(page: 2), until: gate)
        let running = Task.immediate { await model.loadMore() }
        let before = model.finishedMoreReads

        // The row's read finds the other one running and does nothing.
        await model.loadMore()
        await gate.open()
        await running.value

        // The item count did not change, but the row still tries again.
        #expect(model.loadedCount == 12)
        #expect(model.finishedMoreReads != before)
        #expect(model.canLoadMore)
    }

    // MARK: - Cancelled reads

    @Test(arguments: ReadCancellation.allCases)
    func aCancelledReadKeepsTheVideosAndIsNoFailure(_ cancellation: ReadCancellation) async throws {
        let stub = StubVideoTimelineLoader(pages: [Self.query(): [.success(try Self.page(Self.ids(12)))]])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.fail(Self.query(), with: cancellation.error)

        await model.refresh()

        #expect(model.cards.map(\.id) == Self.ids(12))
        #expect(model.failures.isEmpty)
        #expect(model.notice == nil)
        #expect(model.isLoading == false)
    }

    @Test(arguments: ReadCancellation.allCases)
    func aCancelledNextPageKeepsTheVideosAndIsNoFailure(_ cancellation: ReadCancellation) async throws {
        let stub = StubVideoTimelineLoader(
            pages: [Self.query(): [.success(try Self.page(Self.ids(12), hasNext: true))]])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.fail(Self.query(page: 2), with: cancellation.error)

        await model.loadMore()

        #expect(model.cards.map(\.id) == Self.ids(12))
        #expect(model.moreFailure == nil)
        #expect(model.canLoadMore)
        #expect(model.isLoadingMore == false)
    }

    private func model(_ stub: StubVideoTimelineLoader) -> VideoTimelineModel {
        VideoTimelineModel(
            months: { try await stub.months() }, page: { query in try await stub.page(query) })
    }

    private static func query(_ start: ArchiveMonthKey? = nil, page: Int = 1) -> VideoTimelineQuery {
        VideoTimelineQuery(start: start, page: page)
    }

    /// `count` video IDs, `N1` and on: enough that `fill()` reads no further.
    private static func ids(_ count: Int) -> [String] {
        (1...count).map { "N" + String($0) }
    }

    /// A page of videos, newest first. An ID starting with `N` or `B` is
    /// dated in November 2026, any other in October.
    private static func page(
        _ ids: [String], page: Int = 1, source: String = "youtube", formCode: String = "video",
        phase: String = "past", hasNext: Bool = false, isFromCache: Bool = false, revision: Int = 1
    ) throws -> ArchivePage<Video> {
        let videos = try ids.map { id in
            let month = id.hasPrefix("N") || id.hasPrefix("B") ? "11" : "10"
            return try VideoFixtures.video(
                VideoFixtures.json(
                    id: id, source: source, phase: phase, formCode: formCode,
                    publishedAt: "2026-\(month)-09T10:00:00Z"))
        }
        return ArchivePage(
            items: videos, page: page, hasNext: hasNext, total: ids.count, counts: [:],
            isFromCache: isFromCache, fetchedAt: isFromCache ? F.cachedAt : F.fetchedAt, revision: revision)
    }
}
