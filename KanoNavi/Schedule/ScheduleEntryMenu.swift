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
        let links = event.platformPages
        if links.isEmpty == false {
            Divider()
            ForEach(links.enumerated(), id: \.offset) { _, link in
                Button {
                    openURL(link.url)
                } label: {
                    PlatformMark(platform: link.platform)
                }
            }
        }
        if let url = event.announcementURL {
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
