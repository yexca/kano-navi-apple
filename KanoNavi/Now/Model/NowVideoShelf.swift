import Foundation
import KanoNaviCore

/// The wide dashboard's Latest Videos: the videos the projection's shelf
/// lists as out, newest first, whatever group it puts them in. Reservations
/// are Coming Up's, and the spotlight's video is already at the top of the
/// board, so neither is listed.
struct NowVideoShelf: Equatable {
    /// The most videos kept, more than the widest window's row shows.
    static let limit = 8

    var cards: [VideoCard]
    /// The service's count of the videos of the last seven days
    /// (``NowProfile/Counts/videoWindowDays``).
    var recentCount: Int

    init(dashboard: Dashboard, spotlightVideoID: String?) {
        let shelf = dashboard.projection.shelf
        let reservations = Set(shelf.reservations)
        var seen = Set([spotlightVideoID].compactMap(\.self))
        let videos = ([shelf.leadID].compactMap(\.self) + shelf.works + shelf.archives + shelf.shorts)
            .filter { reservations.contains($0) == false && seen.insert($0).inserted }
            .compactMap { dashboard.video(id: $0) }
            // The lead may be a featured video that is not out yet.
            .filter { $0.view.shelfGroup != "reservation" }
        cards = Array(
            videos.map(VideoCard.init(video:))
                .sorted { ($0.time ?? .distantPast) > ($1.time ?? .distantPast) }
                .prefix(Self.limit))
        recentCount = dashboard.summary.counts.videos
    }
}
