import KanoNaviCore
import SwiftUI

/// The Videos tab: one timeline of every dated video, newest first, with the
/// kind and platform filter at the leading end of the navigation bar and the
/// month jump at its trailing end. See `docs/architecture/board-and-timelines.md`.
///
/// The dashboard gives the data revision that makes the timeline read its
/// pages again. `RootView` starts and stops the dashboard store with the
/// scene; this view only reads it.
struct VideosView: View {
    @Environment(DashboardStore.self) private var dashboard
    @Environment(\.services) private var services

    var body: some View {
        NavigationStack {
            if let services {
                VideoTimelineScreen(client: services.client, revision: dashboard.snapshot?.meta.revision)
            }
        }
        // Another server starts the timeline and its stack over.
        .id(services?.client.baseURL)
    }
}

#Preview {
    let client = APIClient(configuration: .main, cache: MemoryResponseCache())
    VideosView()
        .environment(DashboardStore(client: client))
        .environment(\.services, AppServices(client: client, calendar: CalendarReader(client: client)))
}
