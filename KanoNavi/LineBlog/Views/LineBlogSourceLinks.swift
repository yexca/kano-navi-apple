import SwiftUI

/// Where an article was recovered from: its original address and the web
/// archive capture, on one line where they fit. They open outside the app
/// only when the reader taps them.
struct LineBlogSourceLinks: View {
    let original: URL?
    let capture: URL?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 20) {
                links
            }
            VStack(alignment: .leading, spacing: 0) {
                links
            }
        }
        .font(.footnote)
    }

    @ViewBuilder private var links: some View {
        if let original {
            LineBlogSourceLink(title: .LineBlog.originalAddress, url: original)
        }
        if let capture {
            LineBlogSourceLink(title: .LineBlog.archivedCapture, url: capture)
        }
    }
}
