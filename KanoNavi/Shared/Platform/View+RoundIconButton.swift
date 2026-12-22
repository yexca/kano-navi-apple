import SwiftUI

extension View {
    /// The style of a small round icon button. A finger needs a hit area
    /// larger than the circle, so iOS uses ``RoundIconButtonStyle``; a pointer
    /// does not, so macOS draws the system's bordered circle.
    func roundIconButtonStyle() -> some View {
        #if os(iOS)
            buttonStyle(RoundIconButtonStyle())
        #else
            labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
        #endif
    }
}
