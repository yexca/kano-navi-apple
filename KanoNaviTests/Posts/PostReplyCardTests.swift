import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// A reply shows the status it answers and leaves out the @handles its
/// wording opens with; an own thread's post leaves out only its own.
@MainActor
struct PostReplyCardTests {
    private typealias P = PostFixtures

    @Test func replyDropsItsOpeningMentionsAndKeepsLaterOnes() throws {
        var json = P.json(
            id: "1", handle: "kano_example", text: "@friend_example @other_example thanks @friend_example!",
            kind: "reply", replyToStatusID: "S1", replyTo: P.status())
        json["translations"] = [
            "en": ["text": "@friend_example @other_example thanks!", "origin": "machine"]
        ]

        let card = try P.card(json)

        #expect(card.text?.original == "thanks @friend_example!")
        #expect(card.text?.translations?.en?.text == "thanks!")
        #expect(card.replyTo?.authorName == "Friend")
        #expect(card.replyTo?.authorHandle == "@friend_example")
    }

    @Test func ownThreadPostDropsOnlyItsOwnOpeningMentions() throws {
        let card = try P.card(
            P.json(
                id: "2", handle: "kano_example", text: "@Kano_Example @friend_example and more",
                kind: "post", replyToStatusID: "1"))

        #expect(card.text?.original == "@friend_example and more")
        #expect(card.replyTo == nil)
    }

    @Test func postThatAnswersNothingKeepsItsWording() throws {
        let card = try P.card(P.json(id: "1", handle: "kano_example", text: "@friend_example hi"))

        #expect(card.text?.original == "@friend_example hi")
    }

    @Test func replyOfOnlyMentionsHasNoText() throws {
        let card = try P.card(
            P.json(id: "1", text: "@friend_example ", kind: "reply", replyTo: P.status()))

        #expect(card.text == nil)
    }

    @Test func unavailableParentNamesOnlyWhomTheReplyAnswers() throws {
        let card = try P.card(
            P.json(
                id: "1", kind: "reply",
                replyTo: P.status(unavailable: true, name: nil, text: nil, media: [P.media("m1")])))

        let parent = try #require(card.replyTo)
        #expect(parent.isUnavailable)
        #expect(parent.handle == "friend_example")
        #expect(parent.images.isEmpty)
    }

    @Test func statusDeletedOnXLinksNowhereOnX() throws {
        let card = try P.card(P.json(id: "1", kind: "reply", replyTo: P.status(deletedOnX: true)))

        #expect(card.replyTo?.isDeletedOnX == true)
        #expect(card.replyTo?.url == nil)
    }

    @Test func statusWithoutANameShowsItsHandleAndInitial() throws {
        let card = try P.card(P.json(id: "1", kind: "reply", replyTo: P.status(name: nil)))

        #expect(card.replyTo?.authorName == "@friend_example")
        #expect(card.replyTo?.authorHandle == nil)
        #expect(card.replyTo?.avatar == .initial("F"))
    }

    @Test func ownRepostsAreNamedUnderThePost() throws {
        let card = try P.card(
            P.json(
                id: "1",
                ownReposts: [
                    ["accountHandle": "@_sub", "repostedAt": "2026-11-10T05:00:00Z"],
                    [
                        "accountHandle": "kano_example", "repostedAt": "2026-11-11T05:00:00Z",
                        "deletedOnX": true,
                    ],
                ]))

        #expect(card.ownReposts.map(\.account) == ["_sub", "kano_example"])
        #expect(card.ownReposts.map(\.isDeletedOnX) == [false, true])
    }

    @Test func repostCarriesItsAccountTheStatusAndBothDeletionMarks() throws {
        let item = try P.timelineItem(
            P.repost(account: "@kano_example", status: P.status(deletedOnX: true), deletedOnX: true))

        guard case .repost(let repost) = item else {
            Issue.record("The item is not a repost")
            return
        }
        #expect(repost.account == "kano_example")
        #expect(repost.isDeletedOnX)
        #expect(repost.status.isDeletedOnX)
        #expect(repost.status.url == nil)
    }
}
