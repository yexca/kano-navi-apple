import SwiftUI

/// The caption in a column beside the picture, as a wide lightbox shows
/// it, so it never covers the picture; it scrolls when it is long. It
/// starts below the viewer's Close button, which sits over its top.
struct MediaViewerCaptionPanel<Content: View>: View {
    @ViewBuilder let content: Content

    @ScaledMetric(relativeTo: .body) private var width: CGFloat = 300

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 64)
                .padding(.bottom, 20)
        }
        .frame(width: width)
        .background(.black.opacity(0.35))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(.white.opacity(0.12))
                .frame(width: 1)
        }
    }
}
