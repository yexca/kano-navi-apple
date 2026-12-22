import SwiftUI

/// Has a scrolling list's images decoded at once until it first scrolls, so
/// those it opens on are on its first frame and those that scroll into view
/// load in the background.
///
/// It keeps the switch itself, so turning it off redraws neither the screen
/// it modifies nor its list, only the images.
struct FirstScreenImages: ViewModifier {
    @State private var hasScrolled = false

    func body(content: Content) -> some View {
        content
            .environment(\.mediaImageDecodesCachedFilesAtOnce, hasScrolled == false)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y > -geometry.contentInsets.top + 1
            } action: { _, isBelowTop in
                if isBelowTop {
                    hasScrolled = true
                }
            }
    }
}
