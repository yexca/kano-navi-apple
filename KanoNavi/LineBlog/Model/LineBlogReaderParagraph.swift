import Foundation
import KanoNaviCore

/// A paragraph as the reader lays it out, with its machine translations.
nonisolated struct LineBlogReaderParagraph: Hashable, Sendable {
    /// The Japanese original: text and rows of pictures in reading order.
    let segments: [LineBlogSegment]
    /// The translated paragraphs in Chinese and in English; empty for a
    /// language without one.
    let chinese: [LineBlogRichText]
    let english: [LineBlogRichText]

    /// The translated paragraphs shown after the original for `locale`:
    /// none for Japanese, the original, and none for `nil`.
    func translation(in locale: ContentLocale?) -> [LineBlogRichText] {
        switch locale {
        case .zhHans?: chinese
        case .en?: english
        case .ja?, nil: []
        }
    }

    /// What the reader draws for `display`, in reading order.
    ///
    /// - With both languages, the translation follows the whole paragraph.
    /// - A translation alone takes the place of the paragraph's first text,
    ///   and the pictures stay where they are. A paragraph without a
    ///   translation, such as a signature, stays in Japanese, and one whose
    ///   translation lacks a link the Japanese has shows both, so no link is
    ///   out of reach.
    func pieces(for display: LineBlogTranslationDisplay) -> [LineBlogParagraphPiece] {
        let translated = translation(in: display.locale)
        guard case .translation = display, translated.isEmpty == false, keepsLinks(translated) else {
            return segments.map(Self.originalPiece) + translated.map(LineBlogParagraphPiece.translation)
        }
        var pieces: [LineBlogParagraphPiece] = []
        var isPlaced = false
        for segment in segments {
            guard case .text = segment else {
                pieces.append(Self.originalPiece(segment))
                continue
            }
            if isPlaced == false {
                pieces += translated.map(LineBlogParagraphPiece.translationAlone)
                isPlaced = true
            }
        }
        return isPlaced ? pieces : pieces + translated.map(LineBlogParagraphPiece.translationAlone)
    }

    private static func originalPiece(_ segment: LineBlogSegment) -> LineBlogParagraphPiece {
        switch segment {
        case .text(let text): .original(text)
        case .figures(let figures): .figures(figures)
        }
    }

    /// Whether every link of the Japanese is in the translation too.
    private func keepsLinks(_ translated: [LineBlogRichText]) -> Bool {
        let original = segments.reduce(into: Set<LineBlogLinkTarget>()) { links, segment in
            if case .text(let text) = segment {
                links.formUnion(text.links)
            }
        }
        return original.isSubset(of: translated.flatMap(\.links))
    }
}
