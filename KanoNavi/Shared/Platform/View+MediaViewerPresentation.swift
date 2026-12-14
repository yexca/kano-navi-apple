import SwiftUI

extension View {
    /// Presents the image viewer `content` builds while `item` is set:
    /// over the whole screen on iOS, and over the whole window on macOS,
    /// where the window's `mediaViewerHost()` draws it as a lightbox over
    /// the sidebar and content, under the window's toolbar.
    func mediaViewerPresentation<Item: Identifiable, Shown: View>(
        item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> Shown
    ) -> some View {
        #if os(iOS)
            fullScreenCover(item: item, content: content)
        #else
            modifier(MediaViewerWindowPresenter(item: item, shown: content))
        #endif
    }

    /// Holds the window's image viewer over all of its content on macOS;
    /// nothing on iOS, where the viewer covers the screen.
    func mediaViewerHost() -> some View {
        #if os(iOS)
            self
        #else
            modifier(MediaViewerHostModifier())
        #endif
    }

    /// Lets the arrow keys turn the viewer's pages on macOS. iOS turns them
    /// with a swipe.
    func mediaViewerArrowKeys(turn: @escaping (Int) -> Void) -> some View {
        #if os(iOS)
            self
        #else
            modifier(MediaViewerArrowKeys(turn: turn))
        #endif
    }
}

/// What the image viewer does on this platform.
enum MediaViewerPlatform {
    /// A Mac shows the viewer as a lightbox over the window: buttons at the
    /// sides and a filmstrip to turn the pages, the caption beside a wide
    /// window's picture, and no pull down to close, which a Mac has no
    /// gesture for. iOS covers the screen and closes on a pull down.
    static var isLightbox: Bool {
        #if os(iOS)
            false
        #else
            true
        #endif
    }
}

#if os(macOS)
    /// Shows a screen's viewer in the window's host while `item` is set,
    /// and clears `item` when the viewer closes.
    private struct MediaViewerWindowPresenter<Item: Identifiable, Shown: View>: ViewModifier {
        @Binding var item: Item?
        let shown: (Item) -> Shown

        @Environment(\.mediaViewerHost) private var host
        @State private var owner = UUID()

        func body(content: Content) -> some View {
            content
                .onChange(of: item?.id, initial: true) {
                    update()
                }
                .onDisappear {
                    host?.hide(for: owner)
                }
        }

        private func update() {
            guard let host else { return }
            guard let item else {
                host.hide(for: owner)
                return
            }
            let binding = $item
            let viewer = shown(item)
                .environment(
                    \.mediaViewerClose,
                    MediaViewerCloseAction(owner: owner) {
                        binding.wrappedValue = nil
                    })
            host.show(AnyView(viewer), for: owner)
        }
    }

    /// The window's host: the viewer over the sidebar and content, fading in
    /// and out, with the content behind it hidden from VoiceOver. The
    /// window's toolbar stays above it, so the content keeps its layout
    /// while the viewer fades in and out.
    private struct MediaViewerHostModifier: ViewModifier {
        @State private var host = MediaViewerHost()

        func body(content: Content) -> some View {
            content
                .accessibilityHidden(host.presentation != nil)
                .environment(\.mediaViewerHost, host)
                .overlay {
                    if let presentation = host.presentation {
                        presentation.content
                            .id(presentation.owner)
                            .transition(.opacity)
                    }
                }
                .animation(.easeOut(duration: 0.2), value: host.presentation?.owner)
        }
    }

    /// The arrow keys turn the pages while the viewer has the keyboard,
    /// which it takes when it opens.
    private struct MediaViewerArrowKeys: ViewModifier {
        let turn: (Int) -> Void

        @FocusState private var isFocused: Bool

        func body(content: Content) -> some View {
            content
                .focusable()
                .focusEffectDisabled()
                .focused($isFocused)
                .onKeyPress(.leftArrow) {
                    turn(-1)
                    return .handled
                }
                .onKeyPress(.rightArrow) {
                    turn(1)
                    return .handled
                }
                .onAppear {
                    isFocused = true
                }
        }
    }
#endif
