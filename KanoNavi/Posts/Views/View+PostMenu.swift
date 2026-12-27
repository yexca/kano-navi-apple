import SwiftUI

extension View {
    /// Gives a post on a timeline card its context menu. The post gets the
    /// card's own fill, with a margin the layout does not see: on the card
    /// it is invisible, and the preview lifted off the card stays opaque
    /// over the posts behind it.
    func postMenu(_ menu: PostMenu, verticalMargin: CGFloat = 0) -> some View {
        padding(.horizontal, 8)
            .padding(.vertical, verticalMargin)
            .background(Color.groupedCellBackground)
            .contextMenu { menu }
            .padding(.vertical, -verticalMargin)
            .padding(.horizontal, -8)
    }
}
