import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The Now tab's board for one snapshot, in the layout its width allows.
///
/// In a compact width, and in a wide window too narrow for the dashboard,
/// it is one list in a readable column: the profile card, the spotlight,
/// Coming Up, on-sale items and the freshness line. A wide window with the
/// room shows ``NowDashboard``.
struct NowBoardList: View {
    let board: NowBoard
    let comingUp: NowComingUpModel
    let feedURL: URL?
    let now: Date
    let notice: NowNotice?
    let fetchedAt: Date?
    let retry: () async -> Void

    @Environment(\.screenLayout) private var layout
    @Environment(\.locale) private var locale

    /// The narrowest page the spotlight and Coming Up fit side by side in.
    @ScaledMetric(relativeTo: .body) private var dashboardMinimumWidth: CGFloat = 800

    /// The width the board has, which picks its layout.
    @State private var containerWidth: CGFloat = 0

    /// The entry whose details the one-column list opened, held above its
    /// rows so an update that moves the row leaves the sheet open.
    @State private var presented: PresentedEvent?

    /// The picture the viewer opens on, held above both layouts so a change
    /// of layout, as when an iPhone is turned, leaves the viewer open; `nil`
    /// while it is closed.
    @State private var openedPicture: NowPicture?

    var body: some View {
        Group {
            switch boardLayout {
            case .dashboard:
                NowDashboard(
                    board: board, comingUp: comingUp, feedURL: feedURL, now: now, notice: notice,
                    fetchedAt: fetchedAt, retry: retry, openedPicture: $openedPicture)
            case .oneColumn: singleColumn
            }
        }
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.size.width
        } action: { width in
            containerWidth = width
        }
        .sheet(item: $presented) { presented in
            ScheduleEventDetailView(event: presented.event)
        }
        .nowPictureViewer($openedPicture, board: board)
        // Only real changes move rows, and they move quietly: a banner for a
        // failed refresh, or Coming Up entries that differ from the cached
        // ones. An identical read publishes nothing.
        // The cover images at the top are drawn on the first frame when the
        // disk cache has them, instead of popping in a frame later.
        .environment(\.mediaImageDecodesCachedFilesAtOnce, true)
        .animation(.default, value: notice)
        .animation(.default, value: comingUp.result)
    }

    private var boardLayout: NowBoardLayout {
        NowBoardLayout.forWindow(
            layout, width: containerWidth, dashboardMinimumWidth: dashboardMinimumWidth)
    }

    /// The phone's layout, and a narrow window's: every section in one list.
    private var singleColumn: some View {
        List {
            statusSection

            Section {
                profileCard
            }

            spotlightSections

            comingUpSections

            salesSection

            freshnessSection
        }
        .readableContentWidth()
        .nowGreetingBar(updatedLine: board.freshness.updatedLine(now: now, locale: locale))
    }

    @ViewBuilder
    private var statusSection: some View {
        switch notice {
        case .failed(let status, let isSavedCopy):
            Section {
                NowStatusBanner(
                    status: status, isSavedCopy: isSavedCopy, fetchedAt: fetchedAt, retry: retry)
            }
        case .savedCopy, nil:
            // The saved copy's "Updating…" floats over the list
            // (`NowSavedCopyNotice`), so the board does not move for it.
            EmptyView()
        }
    }

    private var profileCard: some View {
        NowProfileCard(profile: board.profile, openedPicture: $openedPicture)
            .listRowInsets(EdgeInsets())
            .listRowBackground(NowProfileCard.background)
    }

    /// The spotlight, then an unannounced Bilibili broadcast it does not
    /// show.
    @ViewBuilder
    private var spotlightSections: some View {
        Section {
            if let spotlight = board.spotlight {
                // A wide window's column has room for the cover beside the
                // details, which keeps the time higher up.
                NowSpotlightTicket(
                    spotlight: spotlight, now: now, coverBeside: layout == .wide,
                    openedPicture: $openedPicture)
            } else {
                NowEmptyTicket()
            }
        }

        if let broadcast = board.liveBroadcast {
            Section {
                NowLiveBroadcastCard(broadcast: broadcast)
            }
        }
    }

    private var comingUpSections: some View {
        NowComingUpSections(
            model: comingUp, dashboardEvents: board.events, shownAbove: board.shownAbove,
            feedURL: feedURL, now: now, open: open)
    }

    private func open(_ event: ScheduleEvent) {
        presented = PresentedEvent(event: event)
    }

    @ViewBuilder
    private var salesSection: some View {
        if board.sales.isEmpty == false {
            Section {
                ForEach(board.sales) { sale in
                    NowSaleRow(sale: sale) {
                        open(sale.event)
                    }
                }
            } header: {
                Text(.Now.salesHeader)
            }
        }
    }

    private var freshnessSection: some View {
        Section {
        } footer: {
            NowFreshnessFooter(freshness: board.freshness, fetchedAt: fetchedAt)
        }
    }
}
