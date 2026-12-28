#if os(macOS)
    import KanoNaviCore
    import SwiftUI
    import Testing

    @testable import KanoNavi

    /// The Now tab's image viewer while the board changes its layout.
    @MainActor
    struct NowPictureViewerTests {
        /// A window made wider or narrower, as turning an iPhone does: the
        /// list and the dashboard take each other's place, and a viewer held
        /// by a card of one closed with it.
        @Test(arguments: [("avatar", 760.0, 1000.0), ("avatar", 1000, 760), ("cover", 760, 1000)])
        func staysOpenWhenTheLayoutChanges(picture: String, width: Double, newWidth: Double) async throws {
            var fixture = DashboardFixture()
            fixture.profile = ["avatarUrl": "https://example.com/media/profile/avatar"]
            fixture.videos = [DashboardFixture.video(id: "v")]
            fixture.spotlight = DashboardFixture.spotlight(mode: "latest", videoID: "v")
            let now = try DashboardFixture.instant("2026-11-08T03:00:00Z")
            let host = MediaViewerHost()
            let hosted = try HostedView(
                NowBoardList(
                    board: NowBoard(dashboard: try fixture.dashboard(), now: now),
                    comingUp: NowComingUpModel(loader: { _ in throw APIError.offline }), feedURL: nil,
                    now: now, notice: nil, fetchedAt: now, retry: {}
                )
                .environment(AppRouter())
                .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
                .environment(\.mediaViewerHost, host),
                size: CGSize(width: width, height: 700))
            defer { hosted.close() }
            // The board picks its layout once it has measured its width.
            try await Task.sleep(for: .milliseconds(200))
            #expect(try await hosted.press(identifier: "now.picture." + picture))
            #expect(await Eventually.wait { host.presentation != nil })

            hosted.resize(to: CGSize(width: newWidth, height: 700))
            try await Task.sleep(for: .milliseconds(300))

            #expect(host.presentation != nil)
        }
    }
#endif
