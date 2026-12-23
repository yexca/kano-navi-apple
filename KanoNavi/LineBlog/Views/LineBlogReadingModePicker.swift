import SwiftUI

/// The choice between the Japanese, both languages and the translation,
/// without a style of its own: segments under an article's title, a list in
/// the toolbar's menu.
struct LineBlogReadingModePicker: View {
    @Binding var mode: LineBlogReadingMode

    var body: some View {
        Picker(selection: $mode) {
            ForEach(LineBlogReadingMode.allCases) { mode in
                Text(mode.label)
                    .tag(mode)
            }
        } label: {
            Text(.LineBlog.readingMode)
        }
    }
}
