import KanoNaviComponents
import KanoNaviCore

/// The post timeline's account filter: the archive's X accounts, then its
/// Bilibili accounts, each with its platform's logo and the timeline's count.
enum PostAccountFilter {
    /// The accounts the month index names, archive-only X accounts included,
    /// in their order; none before the index loads.
    static func accounts(_ archive: PostArchiveAccounts?) -> [PostFilterAccount] {
        guard let archive else { return [] }
        return archive.x.map { PostFilterAccount(code: $0, isBilibili: false) }
            + archive.bilibili.map { PostFilterAccount(code: $0, isBilibili: true) }
    }

    /// The filter's choices: all posts, then each account with the
    /// timeline's count, which the API keys by lowercase handle. Counts are
    /// `nil` before the timeline loads.
    static func options(accounts: [PostFilterAccount], counts: [String: Int], allCount: Int?)
        -> [ArchiveFilterOption]
    {
        let known = allCount != nil
        let all = ArchiveFilterOption(code: nil, label: .localized(.Archive.all), count: allCount)
        return [all]
            + accounts.map { account in
                ArchiveFilterOption(
                    code: account.code,
                    label: account.isBilibili
                        ? .localized(DisplayCodeLabels.platform(.bilibili)) : .verbatim("@" + account.code),
                    logo: account.isBilibili ? .bilibili : .x,
                    count: known ? counts[account.code.lowercased()] ?? 0 : nil)
            }
    }
}
