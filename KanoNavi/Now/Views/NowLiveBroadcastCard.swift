import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// An unannounced Bilibili broadcast that is live now.
struct NowLiveBroadcastCard: View {
    let broadcast: NowLiveBroadcast

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            NowFlowLayout(spacing: 8) {
                LiveIndicator()
                Text(.Now.spotlightLiveOn(String(localized: DisplayCodeLabels.platform(broadcast.platform))))
                    .font(.subheadline.weight(.semibold))
            }
            Text(verbatim: broadcast.title)
                .font(.headline)
            Text(.Now.startedAt(JSTTimeFormat.dateTime(broadcast.startedAt, locale: locale)))
                .foregroundStyle(.secondary)
            NowLinkButtons(links: links)
        }
        .padding(.vertical, 4)
    }

    /// The broadcast's page, when its address is a web page.
    private var links: [NowLink] {
        NowLink.page(on: broadcast.platform, url: broadcast.url, isLive: true).map { [$0] } ?? []
    }
}
