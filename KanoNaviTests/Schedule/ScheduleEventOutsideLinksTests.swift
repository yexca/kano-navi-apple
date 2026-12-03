import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// An entry's menu and detail page open only the web pages its record names.
struct ScheduleEventOutsideLinksTests {
    @Test func platformPagesAndTheAnnouncementAreWebPagesOnly() throws {
        var event = try ScheduleFixtures.event(id: "e1", startsOn: "2026-11-12")
        event.links = [
            EventLink(platform: .youtube, url: URL(string: "tel:0000")),
            EventLink(platform: .bilibili, url: URL(string: "https://live.example.com/1")),
            EventLink(platform: .other, url: nil),
        ]
        event.url = URL(string: "kanonavi://schedule")

        #expect(event.platformPages.map(\.url.absoluteString) == ["https://live.example.com/1"])
        #expect(event.platformPages.map(\.platform) == [.bilibili])
        #expect(event.announcementURL == nil)
    }

    @Test func aWebAnnouncementIsKept() throws {
        let event = try ScheduleFixtures.event(id: "e1", startsOn: "2026-11-12")

        #expect(event.announcementURL?.absoluteString == "https://example.com/e1")
    }
}
