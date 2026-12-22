import SwiftUI

extension View {
    /// The style of a button that is a whole list row. An iOS list draws such
    /// a button as the row itself and highlights it when pressed; a macOS list
    /// draws it as a gray push button inside the row, so there it is plain and
    /// takes clicks across its label's frame.
    func listRowButtonStyle() -> some View {
        #if os(iOS)
            self
        #else
            buttonStyle(.plain)
        #endif
    }
}
