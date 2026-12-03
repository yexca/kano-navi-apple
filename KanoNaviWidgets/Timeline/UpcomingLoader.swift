import Foundation
import KanoNaviCore

/// Reads the widget's calendar range from the service, falling back to the
/// extension's own cache.
nonisolated struct UpcomingLoader: Sendable {
    let client: APIClient

    /// The loader for the running extension, reading `server` and caching in
    /// its own container. Cached responses are keyed by URL, so each server
    /// keeps its own.
    static func live(server: WidgetServer) -> UpcomingLoader {
        UpcomingLoader(
            client: APIClient(
                server: server.server(in: .main),
                cache: FileResponseCache(
                    directory: FileResponseCache.defaultDirectory(named: "KanoNaviWidgets"))
            ))
    }

    /// How many Japan days before today the widget reads.
    static let daysBefore = 6

    /// The six days before today through 13 days ahead, in Japan dates: 20
    /// days in one read. The service lists an entry by the day it starts on,
    /// so the days before today hold an entry still under way: a stream that
    /// began before midnight and is still live or started, or an exhibition
    /// that opened earlier in the week. Six days always reach back to this
    /// week's Monday, as far as the app's Coming Up reaches through the
    /// dashboard. Entries of those days that are over are past at `now` and
    /// drop out of the schedule.
    ///
    /// A failed read returns the cached range, or an earlier day's limited to
    /// these days while it still holds yesterday, marked stale with its fetch
    /// time; returns `nil` when the read fails and neither is cached.
    func load(now: Date) async -> WidgetCalendarResult? {
        let today = JapanDate.date(from: now)
        return try? await CalendarReader(client: client).widgetRange(
            from: today.addingDays(-Self.daysBefore), to: today.addingDays(13),
            needing: today.addingDays(-1), now: now)
    }
}
