import Foundation

/// The post archive's month index, `/api/posts/months`: the months with
/// their per-account counts, and the accounts the archive filters by.
public struct PostMonthsResponse: Codable, Equatable, Sendable {
    public var months: [ArchiveMonth]
    public var revision: Int
    public var accounts: PostArchiveAccounts
}
