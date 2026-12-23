import Foundation
import KanoNaviCore

/// Which machine translation an article shows, and whether the Japanese
/// stands above it.
nonisolated enum LineBlogTranslationDisplay: Hashable, Sendable {
    /// The Japanese alone.
    case original
    /// The Japanese with its translation into this language under it.
    case both(ContentLocale)
    /// The translation into this language in place of the Japanese.
    case translation(ContentLocale)

    /// The reading mode as it applies to an article: the Japanese alone when
    /// the article offers no translation, whatever the mode.
    init(content: ContentLocale, isOffered: Bool, mode: LineBlogReadingMode) {
        guard isOffered, content != .ja else {
            self = .original
            return
        }
        switch mode {
        case .original: self = .original
        case .both: self = .both(content)
        case .translation: self = .translation(content)
        }
    }

    /// The language whose translations show, or `nil` for none.
    var locale: ContentLocale? {
        switch self {
        case .original: nil
        case .both(let locale), .translation(let locale): locale
        }
    }

    /// Whether the article has anything translated to show in the content
    /// language: a paragraph's translation, or the title in that language.
    /// Only then does the reader offer its reading modes and its note.
    /// Japanese is the original, so it never has.
    static func isOffered(content: ContentLocale, title: LocalizedText, layout: LineBlogArticleLayout) -> Bool
    {
        guard content != .ja else { return false }
        return layout.hasTranslation(in: content)
            || LineBlogTitle(title, display: .both(content)).translated != nil
    }
}
