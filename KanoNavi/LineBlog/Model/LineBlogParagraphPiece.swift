import Foundation

/// A piece of a paragraph as the reader draws it.
nonisolated enum LineBlogParagraphPiece: Hashable, Sendable {
    /// The Japanese as written.
    case original(LineBlogRichText)
    /// A machine translation under the Japanese.
    case translation(LineBlogRichText)
    /// A machine translation in place of the Japanese.
    case translationAlone(LineBlogRichText)
    /// A row of pictures.
    case figures([LineBlogFigure])
}
