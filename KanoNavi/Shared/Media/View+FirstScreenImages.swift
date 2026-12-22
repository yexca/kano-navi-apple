import SwiftUI

extension View {
    /// Draws the images this view's scrolling list opens on with its first
    /// frame when the disk cache holds them, instead of fading them in a
    /// moment later. Once the list has scrolled, images load in the
    /// background, so scrolling never waits for one to decode.
    func decodesFirstScreenImagesAtOnce() -> some View {
        modifier(FirstScreenImages())
    }
}
