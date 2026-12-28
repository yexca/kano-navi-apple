import SwiftUI

/// The Now tab in a wide window: one page (``NowDashboardPage``) with the
/// banner running under the bar and the sidebar. The data's status is a
/// button in the bar (``NowFreshnessButton``).
struct NowDashboard: View {
    let board: NowBoard
    let comingUp: NowComingUpModel
    let feedURL: URL?
    let now: Date
    let notice: NowNotice?
    let fetchedAt: Date?
    let retry: () async -> Void
    /// The picture the board's viewer shows.
    @Binding var openedPicture: NowPicture?

    var body: some View {
        // Read outside the page: the page reaches under the bar, so what is
        // measured on it leaves the bar out.
        GeometryReader { geometry in
            NowDashboardPage(
                board: board, comingUp: comingUp, feedURL: feedURL, now: now, notice: notice,
                fetchedAt: fetchedAt, retry: retry, width: geometry.size.width,
                barHeight: geometry.safeAreaInsets.top, openedPicture: $openedPicture)
        }
        .inlineNavigationTitle()
        // The masthead names the board; the title stays for the window's
        // name and accessibility.
        .toolbar(removing: .title)
        .toolbar {
            // Without a title a Mac's toolbar would start with the button.
            ToolbarSpacer(.flexible, placement: .barTrailing)
            ToolbarItem(placement: .barTrailing) {
                NowFreshnessButton(freshness: board.freshness, fetchedAt: fetchedAt, now: now)
            }
        }
    }
}
