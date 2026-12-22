import SwiftUI
import Testing

/// A view on screen in a window of its own, for behavior that only a drawn
/// view has: its layout, its tasks and what it does from frame to frame.
@MainActor
final class HostedView {
    #if canImport(UIKit)
        private let window: UIWindow

        init(_ view: some View, size: CGSize) throws {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            window = UIWindow(windowScene: try #require(scenes.first))
            window.frame = CGRect(origin: .zero, size: size)
            window.rootViewController = UIHostingController(rootView: view)
            window.isHidden = false
            window.layoutIfNeeded()
        }

        func close() {
            window.isHidden = true
            window.rootViewController = nil
        }
    #else
        private let window: NSWindow

        init(_ view: some View, size: CGSize) throws {
            window = NSWindow(
                contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered,
                defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: view)
            window.orderBack(nil)
            window.layoutIfNeeded()
        }

        func close() {
            window.contentView = nil
            window.close()
        }
    #endif
}
