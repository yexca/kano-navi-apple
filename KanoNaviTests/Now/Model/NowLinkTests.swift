import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct NowLinkTests {
    @Test(arguments: [
        ("other", NowLink.Destination.site(host: "shop.example.com")),
        ("youtube", .platform(.youtube)),
        ("bilibili", .platform(.bilibili)),
        ("twitch", .site(host: "shop.example.com")),
    ])
    func platformPageDestination(source: String, expected: NowLink.Destination) throws {
        let url = try #require(URL(string: "https://www.shop.example.com/item"))

        #expect(NowLink.page(on: EventPlatform(videoSource: source), url: url)?.destination == expected)
    }

    @Test(arguments: ["tel:0000", "kanonavi://schedule", "music://example.com/album"])
    func addressThatIsNotAWebPageMakesNoLink(address: String) throws {
        let url = try #require(URL(string: address))

        #expect(NowLink.page(on: .youtube, url: url) == nil)
        #expect(NowLink.announcement(url) == nil)
    }

    /// An entry's links keep only web pages, its announcement included.
    @Test func entryLinksLeaveOutAddressesThatAreNotWebPages() throws {
        var fixture = DashboardFixture()
        fixture.events = [
            DashboardFixture.event(
                id: "e1", startsOn: "2026-11-12",
                links: [
                    ["platform": "youtube", "url": "tel:0000"],
                    ["platform": "bilibili", "url": "https://live.example.com/1"],
                ],
                url: "kanonavi://schedule")
        ]
        let event = try #require(try fixture.dashboard().events.first)

        let links = NowSpotlight.links(event: event)

        #expect(links.map(\.url.absoluteString) == ["https://live.example.com/1"])
    }
}
