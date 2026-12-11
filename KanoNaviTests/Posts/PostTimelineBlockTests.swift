import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// The timeline shows own threads as one block, oldest post first, and one
/// account's reposts on one Japan day as one group, as the web board does.
@MainActor
struct PostTimelineBlockTests {
    private typealias P = PostFixtures

    private func blocks(_ items: [[String: Any]]) throws -> [PostTimelineBlock] {
        PostTimelineBlock.blocks(of: try items.map(P.timelineItem))
    }

    @Test func ownPostsEachAnsweringTheOneBeforeReadAsOneThreadOldestFirst() throws {
        let blocks = try blocks([
            P.json(
                id: "3", handle: "kano_example", publishedAt: "2026-11-10T03:00:00Z", replyToStatusID: "2"),
            P.json(
                id: "2", handle: "Kano_Example", publishedAt: "2026-11-10T02:00:00Z", replyToStatusID: "1"),
            P.json(id: "1", handle: "kano_example", publishedAt: "2026-11-10T01:00:00Z"),
            P.json(id: "0", handle: "kano_example", publishedAt: "2026-11-09T01:00:00Z"),
        ])

        #expect(blocks.map(\.itemIDs) == [["1", "2", "3"], ["0"]])
        // The thread keeps its newest post's ID and its first post's time.
        #expect(blocks.first?.id == "3")
        #expect(
            blocks.first?.date
                == (try P.post(P.json(id: "1", publishedAt: "2026-11-10T01:00:00Z"))).publishedAt)
    }

    @Test func answerFromAnotherAccountOrAPromotedPostStartsItsOwnBlock() throws {
        let blocks = try blocks([
            P.json(id: "3", handle: "_sub", replyToStatusID: "2"),
            P.json(id: "2", handle: "kano_example", promoted: true, replyToStatusID: "1"),
            P.json(id: "1", handle: "kano_example"),
        ])

        #expect(blocks.map(\.itemIDs) == [["3"], ["2"], ["1"]])
    }

    @Test func oneAccountsRepostsOnOneJapanDayGroupNewestFirst() throws {
        let blocks = try blocks([
            P.repost(repostedAt: "2026-11-10T14:00:00Z", status: P.status(id: "A")),
            P.repost(repostedAt: "2026-11-10T03:00:00Z", status: P.status(id: "B")),
            // 23:30 JST on November 9: another Japan day.
            P.repost(repostedAt: "2026-11-09T14:30:00Z", status: P.status(id: "C")),
            P.repost(account: "_sub", repostedAt: "2026-11-09T14:00:00Z", status: P.status(id: "D")),
            P.json(id: "1"),
            P.repost(account: "_sub", repostedAt: "2026-11-09T13:00:00Z", status: P.status(id: "E")),
        ])

        #expect(
            blocks.map(\.itemIDs) == [
                ["repost-kano_example-A", "repost-kano_example-B"], ["repost-kano_example-C"],
                ["repost-_sub-D"], ["1"], ["repost-_sub-E"],
            ])
    }

    @Test func repostsByOneHandleWrittenInAnotherCaseGroupAsOneAccount() throws {
        let blocks = try blocks([
            P.repost(account: "kano_example", repostedAt: "2026-11-10T14:00:00Z", status: P.status(id: "A")),
            P.repost(account: "Kano_Example", repostedAt: "2026-11-10T03:00:00Z", status: P.status(id: "B")),
        ])

        #expect(blocks.map(\.itemIDs) == [["repost-kano_example-A", "repost-Kano_Example-B"]])
    }

    @Test func threadPastMidnightStaysInTheMonthItBegan() throws {
        let blocks = try blocks([
            // 00:30 JST on December 1, answering 23:30 JST on November 30.
            P.json(
                id: "2", handle: "kano_example", publishedAt: "2026-11-30T15:30:00Z", replyToStatusID: "1"),
            P.json(id: "1", handle: "kano_example", publishedAt: "2026-11-30T14:30:00Z"),
        ])

        let sections = PostTimelineSection.grouping(blocks)

        #expect(sections.map(\.id) == ["2026-11"])
    }
}
