import SwiftUI

extension View {
    /// Centres the content of this `ScrollView` or `List` in a column of
    /// readable width when the container is wider than that; see
    /// `ReadableContentWidth`. Use it on screens of reading content, not on
    /// grids, calendars or the image viewer, which use the whole width.
    /// With `isEnabled` false the content keeps the whole width; switching it
    /// keeps the view's identity, so a scroll view keeps its place.
    func readableContentWidth(isEnabled: Bool = true) -> some View {
        modifier(ReadableContentWidth(isEnabled: isEnabled))
    }
}
