import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PostTimelineModelTests {
    private typealias F = ArchiveFixtures
    private typealias P = PostTimelineFixtures

    @Test func firstLoadReadsTheNewestPostsAndTheMonthIndex() async throws {
        let stub = StubPostTimelineLoader(
            months: [.success(F.index())], pages: [P.query(): [.success(try P.page(Self.ids(12)))]])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.start == nil)
        #expect(model.index?.keys == [F.november, F.october])
        #expect(model.items.map(\.id) == Self.ids(12))
        #expect(model.notice == nil)
        #expect(await stub.pageRequests == [P.query()])
    }

    @Test func postsAreGroupedByTheirJapanMonth() async throws {
        let stub = StubPostTimelineLoader(pages: [P.query(): [.success(try P.page(["N1", "N2", "O1"]))]])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.sections.map(\.id) == ["2026-11", "2026-10"])
        #expect(model.sections.map { $0.blocks.flatMap(\.itemIDs) } == [["N1", "N2"], ["O1"]])
    }

    @Test func eachKindHasItsOwnPagesIndexAndCounts() async throws {
        let repost = try PostFixtures.item(PostFixtures.repost(status: PostFixtures.status(id: "A")))
        let stub = StubPostTimelineLoader(
            months: [.success(F.index())],
            pages: [
                P.query(): [.success(try P.page(["N1"], counts: ["kano_example": 7]))],
                P.query(kind: .repost): [.success(P.page(items: [repost], counts: ["kano_example": 3]))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        model.kind = .repost
        #expect(model.accountIndex != nil)
        await model.loadIfNeeded()

        #expect(model.items.map(\.id) == ["repost-kano_example-A"])
        #expect(model.counts == ["kano_example": 3])
        #expect(model.allCount == 1)
        #expect(await stub.monthKinds == [.post, .repost])

        // Posts keep their pages and counts.
        model.kind = .post
        await model.loadIfNeeded()

        #expect(model.items.map(\.id) == ["N1"])
        #expect(model.counts == ["kano_example": 7])
        #expect(await stub.pageRequests == [P.query(), P.query(kind: .repost)])
    }

    @Test func startMonthReadsOnOrBeforeItsLastJapanDate() async throws {
        let stub = StubPostTimelineLoader(
            months: [.success(F.index())],
            pages: [
                P.query(): [.success(try P.page(Self.ids(12)))],
                P.query(F.october): [.success(try P.page(Self.ids(12, prefix: "O")))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        model.start = F.october
        await model.loadIfNeeded()

        #expect(model.items.first?.id == "O1")
        let request = PostTimelineSource.request(for: P.query(F.october))
        #expect(request.until == JapanDate(year: 2026, month: 10, day: 31))

        // Each start keeps its own pages.
        model.start = nil
        await model.loadIfNeeded()

        #expect(model.items.first?.id == "N1")
        #expect(await stub.pageRequests == [P.query(), P.query(F.october)])
    }

    @Test func accountIsTheAPIsFilterWithTheTimelinesCounts() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(Self.ids(12)))],
                P.query(account: "_sub"): [.success(try P.page(["N1", "O1"], handle: "_sub"))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        model.account = "_sub"
        await model.loadIfNeeded()

        #expect(model.items.map(\.id) == ["N1", "O1"])
        #expect(model.counts == ["kano_example": 3, "_sub": 2])
        // All counts the timeline of every account.
        #expect(model.allCount == 12)
        #expect(PostTimelineSource.request(for: P.query(account: "_sub")).account == "_sub")
    }

    @Test func fillReadsOnUntilEnoughPostsAreShown() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(["N1", "N2"], hasNext: true))],
                P.query(page: 2): [.success(try P.page(Self.ids(10, prefix: "O"), page: 2, hasNext: true))],
                P.query(page: 3): [.success(try P.page(["O99"], page: 3))],
            ])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.items.count == 12)
        #expect(model.canLoadMore)
        #expect(await stub.pageRequests == [P.query(), P.query(page: 2)])
    }

    @Test func loadMoreAppendsTheNextPage() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(Self.ids(12), hasNext: true))],
                P.query(page: 2): [.success(try P.page(["O1"], page: 2))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.loadMore()

        #expect(model.items.map(\.id) == Self.ids(12) + ["O1"])
        #expect(model.canLoadMore == false)
        await model.loadMore()
        #expect(await stub.pageRequests == [P.query(), P.query(page: 2)])
    }

    @Test func aPostPushedOntoTheNextPageIsListedOnce() async throws {
        // A post published since page 1 was read moves N12 onto page 2; the
        // page is read at the same revision, so it is only appended.
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(Self.ids(12), hasNext: true))],
                P.query(page: 2): [.success(try P.page(["N12", "O1"], page: 2))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.loadMore()

        #expect(model.items.map(\.id) == Self.ids(12) + ["O1"])
        #expect(await stub.pageRequests == [P.query(), P.query(page: 2)])
    }

    @Test func aPageOfANewerRevisionReadsTheLoadedPagesAgain() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [
                    .success(try P.page(Self.ids(12), hasNext: true)),
                    .success(try P.page(["N0"] + Self.ids(11), hasNext: true, revision: 2)),
                ],
                P.query(page: 2): [.success(try P.page(["N12", "O1"], page: 2, revision: 2))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.loadMore()

        #expect(model.items.map(\.id) == ["N0"] + Self.ids(12) + ["O1"])
        #expect(model.listing?.revision == 2)
        #expect(model.listing?.isMixed == false)
        #expect(
            await stub.pageRequests == [P.query(), P.query(page: 2), P.query(), P.query(page: 2)])
    }

    @Test func aNewRevisionReadsTheLoadedPagesAgainAndReplacesThem() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [
                    .success(try P.page(Self.ids(12), hasNext: true)),
                    // N3 was removed and N0 added.
                    .success(try P.page(Self.withoutN3, hasNext: true, revision: 2)),
                ],
                P.query(page: 2): [
                    .success(try P.page(["O1", "O2"], page: 2, hasNext: true)),
                    .success(try P.page(["O1", "O2"], page: 2, hasNext: true, revision: 2)),
                ],
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await model.loadMore()
        await stub.clearRequests()

        await model.reloadAfterChange(revision: 2)

        #expect(model.items.map(\.id) == Self.withoutN3 + ["O1", "O2"])
        #expect(model.listing?.page == 2)
        #expect(model.notice == nil)
        #expect(await stub.pageRequests == [P.query(), P.query(page: 2)])
    }

    @Test func theRevisionOnScreenIsNotReadAgain() async throws {
        let stub = StubPostTimelineLoader(pages: [P.query(): [.success(try P.page(Self.ids(12)))]])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.clearRequests()

        await model.reloadAfterChange(revision: 1)

        #expect(await stub.pageRequests.isEmpty)
    }

    @Test func aNewRevisionOutdatesTheOtherTimelines() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(Self.ids(12)))],
                P.query(F.october): [
                    .success(try P.page(["O1"])), .success(try P.page(["O0", "O1"], revision: 2)),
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

        #expect(model.items.map(\.id) == ["O0", "O1"])
    }

    @Test func theLoadedPostsStayUntilTheReadsReturn() async throws {
        let gate = TestGate()
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [
                    .success(try P.page(Self.ids(12))),
                    .success(try P.page(["N0"] + Self.ids(12), revision: 2)),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.hold(P.query(), until: gate)

        async let reload: Void = model.reloadAfterChange(revision: 2)
        // A failed wait still opens the gate below, or the read the
        // `async let` holds would never end.
        #expect(await Eventually.wait { await stub.pageRequests.count >= 2 })

        #expect(model.items.map(\.id) == Self.ids(12))
        await gate.open()
        await reload
        #expect(model.items.first?.id == "N0")
    }

    /// A read running since before a new revision may answer with the old
    /// one; the timeline stays out of date and is read again.
    @Test func aReadBegunBeforeAChangeLeavesTheTimelineOutOfDate() async throws {
        let gate = TestGate()
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [
                    .success(try P.page(Self.ids(12))),
                    // The read begun before the change still sees revision 1.
                    .success(try P.page(Self.ids(12))),
                    .success(try P.page(["N0"] + Self.ids(12), revision: 2)),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.hold(P.query(), until: gate)

        let refresh = Task.immediate { await model.refresh() }
        let reload = Task.immediate { await model.reloadAfterChange(revision: 2) }
        await gate.open()
        await refresh.value
        await reload.value

        #expect(model.items.first?.id == "N0")
        #expect(model.staleKeys.isEmpty)
        #expect(await stub.pageRequests == [P.query(), P.query(), P.query()])
    }

    /// The cache's copy is shown when the service cannot answer, and the
    /// timeline is read again when it is shown next.
    @Test func aCachedFallbackLeavesTheTimelineOutOfDate() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [
                    .success(try P.page(["N1"], isFromCache: true)), .success(try P.page(["N0", "N1"])),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        #expect(model.notice == .saved(fetchedAt: F.cachedAt))
        #expect(model.staleKeys == [model.key])

        await model.loadIfNeeded()

        #expect(model.items.map(\.id) == ["N0", "N1"])
        #expect(model.notice == nil)
        #expect(model.staleKeys.isEmpty)
    }

    @Test func failedReadAgainKeepsThePostsOnScreen() async throws {
        let stub = StubPostTimelineLoader(
            pages: [P.query(): [.success(try P.page(Self.ids(12))), .failure(.offline)]])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.refresh()

        #expect(model.items.map(\.id) == Self.ids(12))
        #expect(model.notice == .updateFailed)
    }

    // MARK: - Reaching the service again

    @Test func aFailedReadIsReadAgainOnceTheServiceIsReached() async throws {
        let stub = StubPostTimelineLoader(
            // The first load and the refresh cannot read the month index.
            months: [.failure(.offline), .failure(.offline), .success(F.index())],
            pages: [
                P.query(): [
                    .success(try P.page(["N1"])), .failure(.offline), .success(try P.page(["N0", "N1"])),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await model.refresh()
        #expect(model.notice == .updateFailed)
        #expect(model.index == nil)

        await model.reloadAfterReconnect()

        #expect(model.items.map(\.id) == ["N0", "N1"])
        #expect(model.notice == nil)
        #expect(model.index?.keys == [F.november, F.october])
    }

    @Test func aSavedCopyIsReadAgainOnceTheServiceIsReached() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [
                    .success(try P.page(["N1"], isFromCache: true)), .success(try P.page(["N0", "N1"])),
                ]
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        #expect(model.notice == .saved(fetchedAt: F.cachedAt))

        await model.reloadAfterReconnect()

        #expect(model.items.map(\.id) == ["N0", "N1"])
        #expect(model.notice == nil)
    }

    @Test func aCurrentTimelineIsNotReadAgainWhenTheServiceIsReached() async throws {
        let stub = StubPostTimelineLoader(
            months: [.success(F.index())], pages: [P.query(): [.success(try P.page(["N1"]))]])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.reloadAfterReconnect()

        #expect(await stub.pageRequests == [P.query()])
        #expect(await stub.monthRequests == 1)
    }

    @Test func aFailedNextPageIsReadAgainOnceTheServiceIsReached() async throws {
        let stub = StubPostTimelineLoader(
            months: [.success(F.index())],
            pages: [
                P.query(): [.success(try P.page(Self.ids(12), hasNext: true))],
                P.query(page: 2): [.failure(.offline), .success(try P.page(["O1"], page: 2))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await model.loadMore()
        #expect(model.moreFailure != nil)

        await model.reloadAfterReconnect()

        #expect(model.moreFailure == nil)
        #expect(model.items.map(\.id) == Self.ids(12) + ["O1"])
        #expect(await stub.pageRequests == [P.query(), P.query(page: 2), P.query(page: 2)])
    }

    @Test func aNextPageNotYetAskedForIsNotReadWhenTheServiceIsReached() async throws {
        let stub = StubPostTimelineLoader(
            months: [.success(F.index())],
            pages: [P.query(): [.success(try P.page(Self.ids(12), hasNext: true))]])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.reloadAfterReconnect()

        // The list reads the next page when its end comes on screen.
        #expect(await stub.pageRequests == [P.query()])
    }

    @Test func failedLaterPageKeepsThePostsAndSaysSo() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(Self.ids(12), hasNext: true))],
                P.query(page: 2): [.failure(.offline)],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.loadMore()

        #expect(model.moreFailure != nil)
        #expect(model.items.count == 12)
        #expect(model.canLoadMore)
        #expect(model.notice == nil)
    }

    @Test func failedFirstLoadSaysSoWithNothingOnScreen() async {
        let stub = StubPostTimelineLoader(pages: [P.query(): [.failure(.offline)]])
        let model = model(stub)

        await model.loadIfNeeded()

        #expect(model.listing == nil)
        #expect(model.notice == .loadFailed)
    }

    @Test func cachedNewestPageIsThereBeforeTheFirstRead() async throws {
        let stub = StubPostTimelineLoader(pages: [P.query(): [.success(try P.page(["N0", "N1"]))]])
        let model = PostTimelineModel(
            months: { kind in try await stub.months(kind) }, page: { query in try await stub.page(query) },
            cachedFirstPage: try P.page(["N1"], isFromCache: true))

        #expect(model.items.map(\.id) == ["N1"])
        #expect(model.notice == nil)

        await model.loadIfNeeded()

        #expect(await stub.pageRequests == [P.query()])
        #expect(model.items.map(\.id) == ["N0", "N1"])
        #expect(model.notice == nil)
    }

    @Test func cachedNewestPageIsCalledTheSavedCopyOnlyWhenTheReadFallsBack() async throws {
        let stub = StubPostTimelineLoader(
            pages: [P.query(): [.success(try P.page(["N1"], isFromCache: true))]])
        let model = PostTimelineModel(
            months: { kind in try await stub.months(kind) }, page: { query in try await stub.page(query) },
            cachedFirstPage: try P.page(["N1"], isFromCache: true))

        #expect(model.notice == nil)

        await model.loadIfNeeded()

        #expect(model.notice == .saved(fetchedAt: F.cachedAt))
    }

    @Test func avatarsComeFromThePageThenTheDashboard() async throws {
        let pageAvatar = try #require(URL(string: "https://example.com/media/account-avatar/x/kano_example"))
        let subAvatar = try #require(URL(string: "https://example.com/media/account-avatar/x/_sub"))
        let profile = try #require(URL(string: "https://example.com/media/profile"))
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(["N1"], accountAvatars: ["x:kano_example": pageAvatar]))],
                P.query(account: "_sub"): [.success(try P.page(["N2"], handle: "_sub", accountAvatars: [:]))],
                P.query(account: "other"): [.success(try P.page(["N3"], handle: "other"))],
            ])
        let model = model(stub)
        model.avatarFallback = PostAvatarFallback(
            accountAvatars: ["x:kano_example": subAvatar, "x:_sub": subAvatar], profileAvatarURL: profile)

        await model.loadIfNeeded()
        #expect(model.postCards.first?.avatar == .image(pageAvatar))

        model.account = "_sub"
        await model.loadIfNeeded()
        #expect(model.postCards.first?.avatar == .image(subAvatar))

        // Kano's own post without an avatar entry shows the profile avatar,
        // also when the dashboard's avatars arrive later.
        model.account = "other"
        model.avatarFallback = PostAvatarFallback()
        await model.loadIfNeeded()
        #expect(model.postCards.first?.avatar == .placeholder)
        model.avatarFallback = PostAvatarFallback(accountAvatars: nil, profileAvatarURL: profile)
        #expect(model.postCards.first?.avatar == .image(profile))
    }

    @Test func aReadThatStartsWhileTheSameReadRunsWaitsForIt() async throws {
        let gate = TestGate()
        let stub = StubPostTimelineLoader(pages: [P.query(): [.success(try P.page(Self.ids(12)))]])
        await stub.hold(P.query(), until: gate)
        let model = model(stub)

        async let first: Void = model.loadIfNeeded()
        async let second: Void = model.refresh()
        await gate.open()
        _ = await (first, second)

        #expect(model.items.count == 12)
        #expect(await stub.pageRequests == [P.query()])
    }

    @Test func aNextPageThatAddsNoPostsStillEndsARead() async throws {
        let gate = TestGate()
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [.success(try P.page(Self.ids(12), hasNext: true))],
                // A post published since page 1 pushed N12 onto page 2.
                P.query(page: 2): [.success(try P.page(["N12"], page: 2, hasNext: true))],
            ])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.hold(P.query(page: 2), until: gate)
        let running = Task.immediate { await model.loadMore() }
        let before = model.finishedMoreReads

        // The row's read finds the other one running and does nothing.
        await model.loadMore()
        await gate.open()
        await running.value

        // The item count did not change, but the row still tries again.
        #expect(model.items.count == 12)
        #expect(model.finishedMoreReads != before)
        #expect(model.canLoadMore)
    }

    /// A timeline read at a newer revision than another outdates that one
    /// as it arrives, without a change from the dashboard.
    @Test func aTimelineReadAtANewerRevisionOutdatesTheOthers() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(F.october): [
                    .success(try P.page(["O1"])), .success(try P.page(["O0", "O1"], revision: 2)),
                ],
                P.query(): [.success(try P.page(Self.ids(12), revision: 2))],
            ])
        let model = model(stub)
        model.start = F.october
        await model.loadIfNeeded()
        model.start = nil
        await model.loadIfNeeded()

        model.start = F.october
        await model.loadIfNeeded()

        #expect(model.items.map(\.id) == ["O0", "O1"])
        #expect(await stub.pageRequests == [P.query(F.october), P.query(), P.query(F.october)])
    }

    /// The loaded pages read again after a next page of another revision
    /// can themselves come from two revisions; they are read once more.
    @Test func pagesReadAgainAtMixedRevisionsAreReadOnceMore() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): [
                    .success(try P.page(Self.ids(12), hasNext: true)),
                    .success(try P.page(Self.ids(12), hasNext: true, revision: 2)),
                    .success(try P.page(Self.ids(12), hasNext: true, revision: 3)),
                ],
                P.query(page: 2): [
                    .success(try P.page(["O1"], page: 2, revision: 2)),
                    .success(try P.page(["O1"], page: 2, revision: 3)),
                ],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.loadMore()

        #expect(model.listing?.isMixed == false)
        #expect(model.listing?.revision == 3)
        #expect(model.items.map(\.id) == Self.ids(12) + ["O1"])
        // The first page, the next page, then the loaded pages twice.
        #expect(
            await stub.pageRequests == [
                P.query(), P.query(page: 2), P.query(), P.query(page: 2), P.query(), P.query(page: 2),
            ])
    }

    /// While the data keeps changing under the reads, the pages are read
    /// `maximumReads` times and the last result is shown anyway.
    @Test func pagesThatKeepChangingAreShownAfterTheLastRead() async throws {
        let stub = StubPostTimelineLoader(
            pages: [
                P.query(): try (1...4).map {
                    .success(try P.page(Self.ids(12), hasNext: true, revision: $0))
                },
                // A fourth read fails rather than waiting for pages that
                // stop changing.
                P.query(page: 2): try (2...5).map { .success(try P.page(["O1"], page: 2, revision: $0)) }
                    + [.failure(.offline)],
            ])
        let model = model(stub)
        await model.loadIfNeeded()

        await model.loadMore()

        #expect(model.listing?.isMixed == true)
        #expect(model.items.map(\.id) == Self.ids(12) + ["O1"])
        #expect(model.notice == nil)
        // The first page, the next page, then the loaded pages
        // `maximumReads` times.
        #expect(await stub.pageRequests.count == 2 + 2 * PostTimelineModel.maximumReads)
    }

    // MARK: - Cancelled reads

    @Test(arguments: ReadCancellation.allCases)
    func aCancelledReadKeepsThePostsAndIsNoFailure(_ cancellation: ReadCancellation) async throws {
        let stub = StubPostTimelineLoader(pages: [P.query(): [.success(try P.page(Self.ids(12)))]])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.fail(P.query(), with: cancellation.error)

        await model.refresh()

        #expect(model.items.map(\.id) == Self.ids(12))
        #expect(model.failures.isEmpty)
        #expect(model.notice == nil)
        #expect(model.isLoading == false)
    }

    @Test(arguments: ReadCancellation.allCases)
    func aCancelledNextPageKeepsThePostsAndIsNoFailure(_ cancellation: ReadCancellation) async throws {
        let stub = StubPostTimelineLoader(
            pages: [P.query(): [.success(try P.page(Self.ids(12), hasNext: true))]])
        let model = model(stub)
        await model.loadIfNeeded()
        await stub.fail(P.query(page: 2), with: cancellation.error)

        await model.loadMore()

        #expect(model.items.map(\.id) == Self.ids(12))
        #expect(model.moreFailure == nil)
        #expect(model.canLoadMore)
        #expect(model.isLoadingMore == false)
    }

    private func model(_ stub: StubPostTimelineLoader) -> PostTimelineModel {
        PostTimelineModel(
            months: { kind in try await stub.months(kind) }, page: { query in try await stub.page(query) })
    }

    /// The first page of `ids(12)` after N3 was removed and N0 added.
    private static let withoutN3 = ["N0", "N1", "N2"] + ids(12).dropFirst(3)

    /// `count` post IDs, `N1` and on: enough that `fill()` reads no further.
    private static func ids(_ count: Int, prefix: String = "N") -> [String] {
        (1...count).map { prefix + String($0) }
    }
}
