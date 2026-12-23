import SwiftUI

/// A neighbouring article's title on its card.
struct LineBlogNeighborTitle: View {
    let title: LineBlogTitle

    var body: some View {
        if let heading = title.original ?? title.translated {
            Text(verbatim: heading)
                .font(.subheadline.weight(.semibold))
            if title.original != nil, let translated = title.translated {
                Text(verbatim: translated)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } else {
            Text(.LineBlog.untitled)
                .font(.subheadline.weight(.semibold))
        }
    }
}
