import Foundation
import KanoNaviCore

/// The @handles a reply's wording opens with, which X adds and the archive
/// leaves out, since the reply shows whom it answers.
nonisolated enum PostMentions {
    /// One opening @handle, as X writes it, and the space after. Built on
    /// each use, since a `Regex` is not `Sendable`.
    private static var leading: Regex<(Substring, Substring)> { /^\s*@([A-Za-z0-9_]{1,15})(?:\s+|$)/ }

    /// `text` without the @mentions it opens with; later mentions stay.
    /// With `only`, it drops just the opening mentions of that handle,
    /// compared without case, and stops at the first other one.
    static func strippingLeading(_ text: String, only: String? = nil) -> String {
        var rest = Substring(text)
        while let match = rest.prefixMatch(of: leading) {
            if let only, match.output.1.lowercased() != only.lowercased() {
                break
            }
            rest = rest[match.range.upperBound...]
        }
        return String(rest)
    }

    /// The translations with the same mentions dropped from each.
    static func strippingLeading(_ translations: Translations?, only: String? = nil) -> Translations? {
        guard var translations else { return nil }
        for path in [\Translations.en, \.ja, \.zhCN] {
            if let text = translations[keyPath: path]?.text {
                translations[keyPath: path]?.text = strippingLeading(text, only: only)
            }
        }
        return translations
    }
}
