import SwiftUI

/// A paragraph with its translation close under it, or in its place.
/// Size and colour set a translation apart for the eye; VoiceOver reads
/// "Machine translation" with it.
struct LineBlogParagraphView: View {
    let paragraph: LineBlogReaderParagraph
    let display: LineBlogTranslationDisplay
    let pictographs: LineBlogPictographStore
    /// Opens a picture in the viewer.
    let open: (LineBlogPicture) -> Void

    var body: some View {
        let pieces = paragraph.pieces(for: display)
        VStack(alignment: .leading, spacing: 6) {
            ForEach(pieces.indices, id: \.self) { index in
                switch pieces[index] {
                case .original(let text):
                    LineBlogTextView(text: text, style: .reading, pictographs: pictographs)
                case .translation(let text):
                    LineBlogTextView(text: text, style: .translation, pictographs: pictographs)
                        .accessibilityValue(Text(.LineBlog.machineTranslation))
                case .translationAlone(let text):
                    LineBlogTextView(text: text, style: .reading, pictographs: pictographs)
                        .accessibilityValue(Text(.LineBlog.machineTranslation))
                case .figures(let figures):
                    LineBlogFigureRow(figures: figures, open: open)
                }
            }
        }
    }
}
