import Foundation
import KanoNaviComponents
import KanoNaviCore

/// The words the spotlight's ticket and the wide dashboard's hero share.
extension NowSpotlight {
    /// The ticket's heading. A live ticket's badge already says "Live", so
    /// only an unannounced broadcast adds where it is live; an entry in
    /// progress reads "Happening Now".
    var kicker: LocalizedStringResource? {
        switch mode {
        case .liveNow: .Now.spotlightLiveOn(String(localized: DisplayCodeLabels.platform(.bilibili)))
        case .next:
            if isLive {
                nil
            } else if isOngoing {
                .Now.spotlightOngoing
            } else {
                .Now.spotlightNext
            }
        case .latest: .Now.spotlightLatest
        }
    }

    /// Whether the ticket counts down to its start at `now`.
    func countsDown(at now: Date) -> Bool {
        guard mode == .next, isLive == false, let startsAt else { return false }
        return startsAt > now
    }

    /// The ticket's start as a JST date and time; an estimate reads "about".
    /// `nil` for a date-only entry.
    func startText(locale: Locale) -> String? {
        guard let startsAt else { return nil }
        let value = JSTTimeFormat.dateTime(startsAt, locale: locale)
        return timePrecision == "approximate" ? String(localized: .Now.approximately(value)) : value
    }
}
