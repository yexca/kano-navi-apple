import Foundation

extension NowFreshness.Summary {
    /// The summary in a few words, such as "Some sources had warnings"; the
    /// freshness header when all is well.
    var title: LocalizedStringResource {
        switch self {
        case .healthy: .Now.freshnessHeader
        case .running: .Now.freshnessRunning
        case .warnings: .Now.freshnessWarnings
        case .notReadForADay: .Now.freshnessNotReadForADaySummary
        case .failed: .Now.freshnessFailed
        }
    }
}
