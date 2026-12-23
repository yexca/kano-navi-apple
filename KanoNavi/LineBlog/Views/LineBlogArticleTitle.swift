import SwiftUI

/// An article's title as its heading: as written with the translation under
/// it, or the one of them that shows.
struct LineBlogArticleTitle: View {
    let title: LineBlogTitle

    var body: some View {
        if let original = title.original {
            Text(verbatim: original)
                .font(.title.bold())
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)
            if let translated = title.translated {
                Text(verbatim: translated)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .accessibilityValue(Text(.LineBlog.machineTranslation))
            }
        } else if let translated = title.translated {
            Text(verbatim: translated)
                .font(.title.bold())
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)
                .accessibilityValue(Text(.LineBlog.machineTranslation))
        } else {
            Text(.LineBlog.untitled)
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
        }
    }
}
