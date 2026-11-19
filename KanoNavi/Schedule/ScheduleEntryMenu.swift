import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The context menu of an entry in the wide layout: Show Details, the
/// entry's platform links, its original announcement, and Copy Link for
/// that announcement. Links open with `openURL`.
struct ScheduleEntryMenu: View {
    let event: ScheduleEvent
    let showDetails: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        Button(.Schedule.showDetails, systemImage: "info.circle", action: showDetails)
        let links = (event.links ?? []).compactMap { link in link.url.map { (link.platform, $0) } }
        if links.isEmpty == false {
            Divider()
            ForEach(links.enumerated(), id: \.offset) { _, link in
                Button {
                    openURL(link.1)
                } label: {
                    PlatformMark(platform: link.0)
                }
            }
        }
        if let url = event.url {
            Divider()
            Button(.Schedule.openOriginal, systemImage: "arrow.up.right.square") {
                openURL(url)
            }
            Button(.Schedule.copyLink, systemImage: "link") {
                Pasteboard.copy(url)
            }
        }
    }
}
