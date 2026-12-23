import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct NowVideoShelfTests {
    /// A shelf whose groups interleave in time, with a reservation.
    private func fixture(leadID: String? = nil) -> DashboardFixture {
        var fixture = DashboardFixture()
        fixture.videos = [
            DashboardFixture.video(id: "work-old", publishedAt: "2026-11-01T12:00:00Z", shelfGroup: "work"),
            DashboardFixture.video(id: "work-new", publishedAt: "2026-11-09T12:00:00Z", shelfGroup: "work"),
            DashboardFixture.video(id: "archive", publishedAt: "2026-11-08T12:00:00Z", shelfGroup: "archive"),
            DashboardFixture.video(id: "short", publishedAt: "2026-11-07T12:00:00Z", shelfGroup: "short"),
            DashboardFixture.video(
                id: "reserved", scheduledAt: "2026-11-12T12:00:00Z", shelfGroup: "reservation"),
        ]
        fixture.shelf = [
            "leadId": leadID ?? NSNull(), "leadIsFeatured": leadID != nil, "reservations": ["reserved"],
            "works": ["work-new", "work-old"].filter { $0 != leadID }, "archives": ["archive"],
            "shorts": ["short"],
        ]
        fixture.counts = ["upcomingEvents": 0, "posts": 0, "videos": 3]
        return fixture
    }

    @Test func groupsMergeNewestFirstWithoutReservations() throws {
        let shelf = NowVideoShelf(dashboard: try fixture().dashboard(), spotlightVideoID: nil)

        #expect(shelf.cards.map(\.id) == ["work-new", "archive", "short", "work-old"])
        #expect(shelf.recentCount == 3)
    }

    @Test func leadTakesItsPlaceInTimeAndIsListedOnce() throws {
        let shelf = NowVideoShelf(
            dashboard: try fixture(leadID: "work-old").dashboard(), spotlightVideoID: nil)

        #expect(shelf.cards.map(\.id) == ["work-new", "archive", "short", "work-old"])
    }

    @Test func featuredReservationIsNotAVideoThatIsOut() throws {
        let dashboard = try fixture(leadID: "reserved").dashboard()

        #expect(
            NowVideoShelf(dashboard: dashboard, spotlightVideoID: nil).cards.map(\.id).contains("reserved")
                == false)
    }

    @Test func spotlightVideoIsNotRepeated() throws {
        let shelf = NowVideoShelf(dashboard: try fixture().dashboard(), spotlightVideoID: "work-new")

        #expect(shelf.cards.map(\.id) == ["archive", "short", "work-old"])
    }

    @Test func idsTheDashboardHasNoVideoForAreSkipped() throws {
        var fixture = fixture()
        fixture.videos.removeAll { $0["id"] as? String == "archive" }

        let shelf = NowVideoShelf(dashboard: try fixture.dashboard(), spotlightVideoID: nil)

        #expect(shelf.cards.map(\.id) == ["work-new", "short", "work-old"])
    }
}
