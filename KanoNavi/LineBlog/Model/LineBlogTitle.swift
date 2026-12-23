import Foundation
import KanoNaviCore

/// An article's title as the reader shows it: the Japanese original, the
/// title in the translations' language, or both.
nonisolated struct LineBlogTitle: Equatable, Sendable {
    /// The title as written, or the first language that has one. `nil`
    /// when the translation stands in its place, and when the archive has
    /// no title at all.
    let original: String?
    /// The title in the translations' language, when translations show and
    /// it differs from the original.
    let translated: String?

    init(_ title: LocalizedText, display: LineBlogTranslationDisplay) {
        let written = title.resolved(for: .ja, fallback: LocalizedText.japaneseOriginalFallback)?.text
        if let locale = display.locale, let text = title.text(in: locale), text != written {
            translated = text
        } else {
            translated = nil
        }
        if case .translation = display, translated != nil {
            original = nil
        } else {
            original = written
        }
    }

    /// The title a list shows for `locale`: in that language when the
    /// archive has it, otherwise the Japanese original.
    static func listTitle(_ title: LocalizedText, locale: ContentLocale) -> String? {
        title.resolved(for: locale, fallback: LocalizedText.japaneseOriginalFallback)?.text
    }
}
