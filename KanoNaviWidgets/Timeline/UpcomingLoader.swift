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

    /// Yesterday through 13 days ahead, in Japan dates. The service lists an
    /// entry by the day it starts on, so yesterday holds a stream that began
    /// before midnight and is still live or started; its entries that are over
    /// are past at `now` and drop out of the schedule.
    ///
    /// A failed read returns the cached range, or an earlier day's limited to
    /// these days, marked stale with its fetch time; returns `nil` when the
    /// read fails and neither is cached.
    func load(now: Date) async -> WidgetCalendarResult? {
        let today = JapanDate.date(from: now)
        return try? await CalendarReader(client: client).widgetRange(
            from: today.addingDays(-1), to: today.addingDays(13), now: now)
    }
}
