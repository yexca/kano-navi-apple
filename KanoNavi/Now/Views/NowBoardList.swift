import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The Now tab's sections for one snapshot: the profile card, the spotlight, Coming Up, on-sale
/// items and the freshness line.
///
/// In a compact width, and in a wide window too narrow for two columns, they
/// form one list in a readable column. A wide window wide enough holds a
/// dashboard of two lists, as the web board's wide layout: the spotlight,
/// Coming Up and Recently in a main column, and beside it a side column with
/// the profile card, On Sale and the freshness line. Each column scrolls on
/// its own, so the spotlight stays at the top of the window.
struct NowBoardList: View {
    let board: NowBoard
    let comingUp: NowComingUpModel
    let feedURL: URL?
    let now: Date
    let notice: NowNotice?
    let fetchedAt: Date?
    let retry: () async -> Void

    @Environment(\.screenLayout) private var layout

    /// The side column's width, enough for the profile card's links in a row.
    @ScaledMetric(relativeTo: .body) private var sideColumnWidth: CGFloat = 360
    /// The narrowest the main column gets before the board falls back to one
    /// column.
    @ScaledMetric(relativeTo: .body) private var mainColumnMinimumWidth: CGFloat = 440
    /// The widest the two columns get together; a wider window centres them.
    @ScaledMetric(relativeTo: .body) private var dashboardMaximumWidth: CGFloat = 1160

    /// The width the board has, which picks its layout.
    @State private var containerWidth: CGFloat = 0

    var body: some View {
        Group {
            switch boardLayout {
            case .dashboard: dashboard
            case .oneColumn: singleColumn
            }
        }
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.size.width
        } action: { width in
            containerWidth = width
        }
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
            layout, width: containerWidth, sideColumnWidth: sideColumnWidth,
            mainColumnMinimumWidth: mainColumnMinimumWidth)
    }

    /// The phone's layout, and a narrow window's: every section in one list.
    private var singleColumn: some View {
        List {
            statusSection

            Section {
                profileCard
            }

            // A wide window's column has room for the cover beside the
            // details, which keeps the time higher up.
            spotlightSections(coverBeside: layout == .wide)

            comingUpSections

            salesSection

            freshnessSection
        }
        .readableContentWidth()
    }

    /// The wide layout: the main column, and the side column after it.
    private var dashboard: some View {
        HStack(alignment: .top, spacing: 0) {
            List {
                statusSection
                spotlightSections(coverBeside: true)
                comingUpSections
            }

            Divider()

            List {
                Section {
                    profileCard
                }
                salesSection
                freshnessSection
            }
            .frame(width: sideColumnWidth)
        }
        // A window wider than both columns centres them, the lists' own
        // backgrounds still spanning it.
        .safeAreaPadding(
            .horizontal,
            NowBoardLayout.centeringPadding(width: containerWidth, maximumWidth: dashboardMaximumWidth))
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
        NowProfileCard(profile: board.profile)
            .listRowInsets(EdgeInsets())
            .listRowBackground(NowProfileCard.background)
    }

    /// The spotlight, then an unannounced Bilibili broadcast it does not
    /// show.
    /// - Parameter coverBeside: Whether the spotlight's cover sits beside its
    ///   details instead of above them.
    @ViewBuilder
    private func spotlightSections(coverBeside: Bool) -> some View {
        Section {
            if let spotlight = board.spotlight {
                NowSpotlightTicket(spotlight: spotlight, now: now, coverBeside: coverBeside)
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
            feedURL: feedURL,
            now: now)
    }

    @ViewBuilder
    private var salesSection: some View {
        if board.sales.isEmpty == false {
            Section {
                ForEach(board.sales) { sale in
                    NowSaleRow(sale: sale)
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
