import Foundation
import KanoNaviCore

extension ScheduleEvent {
    /// The entry's platform pages in API order, each a web address
    /// (`OutsideURL`); a link without one is left out.
    nonisolated var platformPages: [(platform: EventPlatform, url: URL)] {
        (links ?? []).compactMap { link in OutsideURL.web(link.url).map { (link.platform, $0) } }
    }

    /// The entry's original announcement, when its address is a web page.
    nonisolated var announcementURL: URL? {
        OutsideURL.web(url)
    }
}
