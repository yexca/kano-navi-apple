import Foundation

/// Which words of an article the reader shows: the person's choice, kept for
/// every article. `LineBlogTranslationDisplay` applies it to an article.
nonisolated enum LineBlogReadingMode: String, CaseIterable, Identifiable, Sendable {
    /// The Japanese as written.
    case original
    /// Each paragraph with its translation under it.
    case both
    /// The translation in place of the Japanese.
    case translation

    var id: Self { self }

    var label: LocalizedStringResource {
        switch self {
        case .original: .LineBlog.readingModeOriginal
        case .both: .LineBlog.readingModeBoth
        case .translation: .LineBlog.readingModeTranslation
        }
    }
}
