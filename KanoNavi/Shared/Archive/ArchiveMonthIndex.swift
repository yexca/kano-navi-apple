import Foundation
import KanoNaviCore

/// An archive's month index: every month that holds an item, newest first,
/// the post archive's filter accounts, and where the index came from.
nonisolated struct ArchiveMonthIndex: Equatable, Sendable {
    var months: [ArchiveMonth]
    /// The accounts the post archive filters by; `nil` for the video index.
    var postAccounts: PostArchiveAccounts?
    var isFromCache: Bool
    var fetchedAt: Date

    /// The index from a month-index read, newest month first. The API lists
    /// months oldest first; months it writes in another form are left out.
    init(_ result: ReadResult<ArchiveMonthsResponse>) {
        self.init(months: result.value.months, isFromCache: result.isFromCache, fetchedAt: result.fetchedAt)
    }

    /// The post archive's index, with the accounts it filters by.
    init(_ result: ReadResult<PostMonthsResponse>) {
        self.init(
            months: result.value.months, postAccounts: result.value.accounts,
            isFromCache: result.isFromCache, fetchedAt: result.fetchedAt)
    }

    init(months: [ArchiveMonth], postAccounts: PostArchiveAccounts? = nil, isFromCache: Bool, fetchedAt: Date)
    {
        self.months = months.filter { ArchiveMonthKey(rawValue: $0.month) != nil }
            .sorted { $0.month > $1.month }
        self.postAccounts = postAccounts
        self.isFromCache = isFromCache
        self.fetchedAt = fetchedAt
    }

    /// The months as keys, newest first.
    var keys: [ArchiveMonthKey] {
        months.compactMap { ArchiveMonthKey(rawValue: $0.month) }
    }

    /// The index entry of a month.
    func month(_ key: ArchiveMonthKey) -> ArchiveMonth? {
        months.first { $0.month == key.rawValue }
    }
}
