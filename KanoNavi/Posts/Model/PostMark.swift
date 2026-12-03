import Foundation
import KanoNaviCore

/// How a post by another account than Kano's own says why the board shows
/// it, as the service's `promoted` and `repostedBy` describe it.
enum PostMark: Equatable {
    /// A related account's post promoted onto the board, such as the
    /// agency's.
    case agency
    /// A post Kano's accounts reposted: those accounts' handles without `@`,
    /// first sighting first.
    case reposted(by: [String])

    /// The post's mark, or `nil` for Kano's own post. A post that names the
    /// accounts that reposted it is a repost, whatever its author.
    init?(post: Post) {
        let accounts = (post.repostedBy ?? []).compactMap(Self.handle)
        if accounts.isEmpty == false {
            self = .reposted(by: accounts)
        } else if post.promoted == true {
            self = .agency
        } else {
            return nil
        }
    }

    /// The reposting accounts as one list in the locale's form, such as
    /// "@a and @b".
    static func accountList(_ accounts: [String], locale: Locale) -> String {
        accounts.map { "@" + $0 }.formatted(.list(type: .and).locale(locale))
    }

    /// A handle without `@` or surrounding space, or `nil` when none is left.
    private static func handle(_ account: String) -> String? {
        var handle = account.trimmingCharacters(in: .whitespaces)
        if handle.hasPrefix("@") {
            handle.removeFirst()
        }
        return handle.isEmpty ? nil : handle
    }
}
