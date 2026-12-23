import SwiftUI

/// The toolbar's way to the reading modes, for changing them once the
/// title's segments have scrolled away.
struct LineBlogReadingModeMenu: View {
    @Binding var mode: LineBlogReadingMode

    var body: some View {
        Menu {
            LineBlogReadingModePicker(mode: $mode)
                .pickerStyle(.inline)
        } label: {
            Label {
                Text(.LineBlog.readingMode)
            } icon: {
                Image(systemName: "translate")
            }
        }
        .accessibilityIdentifier("lineblog.readingMode")
    }
}
