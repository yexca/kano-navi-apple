import KanoNaviCore
import SwiftUI

/// The scrolling page of ``NowDashboard``: the banner under the bar, who the
/// board is about, the spotlight beside Coming Up, On Sale, and the newest
/// videos.
struct NowDashboardPage: View {
    let board: NowBoard
    let comingUp: NowComingUpModel
    let feedURL: URL?
    let now: Date
    let notice: NowNotice?
    let fetchedAt: Date?
    let retry: () async -> Void
    /// The page's width, the sidebar left out.
    let width: CGFloat
    /// The height of the bar the banner runs under.
    let barHeight: CGFloat
    /// The picture the board's viewer shows.
    @Binding var openedPicture: NowPicture?

    /// Coming Up's width beside the spotlight.
    @ScaledMetric(relativeTo: .body) private var comingUpWidth: CGFloat = 300
    /// The widest the content gets; a wider window centres it.
    @ScaledMetric(relativeTo: .body) private var maximumWidth: CGFloat = 1160

    /// The space at the page's sides, and between its two columns.
    private static let margin: CGFloat = 24

    var body: some View {
        let upcoming = comingUp.events.map {
            NowComingUp(
                calendarEvents: $0, dashboardEvents: board.events, shownAbove: board.shownAbove, now: now,
                limit: NowComingUpColumn.limit)
        }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                NowMasthead(
                    profile: board.profile,
                    bannerHeight: barHeight + NowBoardLayout.bannerHeight(width: width),
                    margin: sideMargin, openedPicture: $openedPicture)

                VStack(alignment: .leading, spacing: 32) {
                    if case .failed(let status, let isSavedCopy) = notice {
                        NowStatusBanner(
                            status: status, isSavedCopy: isSavedCopy, fetchedAt: fetchedAt, retry: retry
                        )
                        .nowDashboardCard()
                    }

                    HStack(alignment: .top, spacing: Self.margin) {
                        spotlight
                        if NowComingUp.needsColumn(upcoming, notice: comingUp.notice) {
                            NowComingUpColumn(model: comingUp, comingUp: upcoming, feedURL: feedURL, now: now)
                                .frame(width: comingUpWidth)
                        }
                    }
                    // The spotlight is as tall as Coming Up beside it.
                    .fixedSize(horizontal: false, vertical: true)

                    if board.sales.isEmpty == false {
                        NowSalesGrid(sales: board.sales)
                    }

                    if board.videoShelf.cards.isEmpty == false {
                        NowVideoShelfSection(shelf: board.videoShelf)
                    }
                }
                .padding(.horizontal, sideMargin)
                .padding(.top, 20)
                .padding(.bottom, 28)
            }
        }
        // The banner is behind the bar.
        .ignoresSafeArea(edges: .top)
    }

    /// The spotlight, over an unannounced Bilibili broadcast it does not
    /// show.
    private var spotlight: some View {
        VStack(alignment: .leading, spacing: 16) {
            NowHero(spotlight: board.spotlight, now: now, openedPicture: $openedPicture)
            if let broadcast = board.liveBroadcast {
                NowLiveBroadcastCard(broadcast: broadcast)
                    .nowDashboardCard()
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var sideMargin: CGFloat {
        max(Self.margin, NowBoardLayout.centeringPadding(width: width, maximumWidth: maximumWidth))
    }
}
