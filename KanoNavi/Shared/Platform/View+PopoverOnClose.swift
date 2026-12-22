import SwiftUI

extension View {
    /// A popover, or a sheet on iPhone, that runs `onClose` when it closes.
    ///
    /// iOS runs it after the closing animation, so what it changes is not
    /// rebuilt under the animation. macOS reports that a popover's content
    /// disappeared only late, often not before the next click, so there it
    /// runs as the popover starts to close, in a window of its own.
    func popover(
        isPresented: Binding<Bool>, onClose: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> some View
    ) -> some View {
        #if os(iOS)
            popover(isPresented: isPresented) {
                content()
                    .onDisappear(perform: onClose)
            }
        #else
            popover(isPresented: isPresented, content: content)
                .onChange(of: isPresented.wrappedValue) { _, isPresented in
                    if isPresented == false {
                        onClose()
                    }
                }
        #endif
    }
}
