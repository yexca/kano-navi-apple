import SwiftUI

extension View {
    /// Shows `inspector` beside this view while `isPresented` is on, in the
    /// wide layout only. The compact layout has no inspector at all, not even
    /// a hidden one: see ``WideInspector``.
    func wideInspector(
        isPresented: Binding<Bool>, @ViewBuilder inspector: @escaping () -> some View
    ) -> some View {
        modifier(WideInspector(isPresented: isPresented, inspector: inspector))
    }
}

/// An inspector the compact layout leaves out.
///
/// An inspector, shown or not, puts a container of its own between the
/// navigation bar and the list. On an iPhone the bar's large title and
/// subtitle then grow and shrink against the list's insets, and a fast scroll
/// back to the top could leave the two laying each other out without end,
/// which froze the app.
private struct WideInspector<Inspector: View>: ViewModifier {
    @Binding var isPresented: Bool
    let inspector: () -> Inspector

    @Environment(\.screenLayout) private var layout

    init(isPresented: Binding<Bool>, @ViewBuilder inspector: @escaping () -> Inspector) {
        _isPresented = isPresented
        self.inspector = inspector
    }

    func body(content: Content) -> some View {
        if layout == .wide {
            content.inspector(isPresented: $isPresented, content: inspector)
        } else {
            content
        }
    }
}
