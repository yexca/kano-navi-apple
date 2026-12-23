import SwiftUI
import Testing

/// A view on screen in a window of its own, for behavior that only a drawn
/// view has: its layout, its tasks and what it does from frame to frame.
@MainActor
final class HostedView {
    #if canImport(UIKit)
        let window: UIWindow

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

        /// The height of what the first vertical scroll view scrolls, or
        /// `nil` without one.
        var scrollHeight: CGFloat? { scrollView(in: window)?.contentSize.height }

        func scroll(to offset: CGFloat) {
            scrollView(in: window)?.contentOffset.y = offset
        }

        /// The first scroll view, outermost first, that scrolls vertically.
        private func scrollView(in view: UIView) -> UIScrollView? {
            if let scrollView = view as? UIScrollView,
                scrollView.contentSize.height > scrollView.bounds.height
            {
                return scrollView
            }
            return view.subviews.lazy.compactMap { self.scrollView(in: $0) }.first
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

        /// The height of what the first vertical scroll view scrolls, or
        /// `nil` without one.
        var scrollHeight: CGFloat? {
            window.contentView.flatMap { scrollView(in: $0) }?.documentView?.frame.height
        }

        func scroll(to offset: CGFloat) {
            guard let scrollView = window.contentView.flatMap({ scrollView(in: $0) }) else { return }
            scrollView.contentView.scroll(to: CGPoint(x: 0, y: offset))
            scrollView.reflectScrolledClipView(scrollView.contentView)
        }

        /// Gives the window another size at once, as zooming it does.
        func resize(to size: CGSize) {
            window.setContentSize(size)
            window.layoutIfNeeded()
        }

        /// How far below the top of the first vertical scroll view the element
        /// with an accessibility label starts, in whole points, as the
        /// system's accessibility API places it. `nil` when there is none,
        /// which can also be the first look (see `press(identifier:)`).
        func offsetInScrollView(ofElementLabeled label: String) -> CGFloat? {
            guard let scrollView = window.contentView.flatMap({ scrollView(in: $0) }),
                let screen = NSScreen.screens.first, let root = accessibilityWindow,
                let target = element(label, for: kAXDescriptionAttribute, in: root),
                let value = attribute(kAXPositionAttribute, of: target),
                CFGetTypeID(value) == AXValueGetTypeID()
            else { return nil }
            var position = CGPoint.zero
            AXValueGetValue(unsafeDowncast(value, to: AXValue.self), .cgPoint, &position)
            // The API counts down from the top of the first screen.
            let frame = window.convertToScreen(scrollView.convert(scrollView.bounds, to: nil))
            return (position.y - (screen.frame.maxY - frame.maxY)).rounded()
        }

        /// Presses the element with an accessibility identifier through the
        /// system's accessibility API, as VoiceOver does. `false` when no
        /// such element shows up. SwiftUI makes its elements only once the
        /// API has asked for them, so the first look may find none.
        func press(identifier: String) async throws -> Bool {
            for _ in 0..<50 {
                if let window = accessibilityWindow,
                    let target = element(identifier, for: kAXIdentifierAttribute, in: window)
                {
                    return AXUIElementPerformAction(target, kAXPressAction as CFString) == .success
                }
                try await Task.sleep(for: .milliseconds(20))
            }
            return false
        }

        /// The window in the accessibility API, found among the app's by an
        /// identifier of its own.
        private var accessibilityWindow: AXUIElement? {
            let identifier = "HostedView-\(ObjectIdentifier(window).hashValue)"
            window.setAccessibilityIdentifier(identifier)
            return element(
                identifier, for: kAXIdentifierAttribute, in: AXUIElementCreateApplication(getpid()))
        }

        /// The first element whose attribute `name` is `text`.
        private func element(_ text: String, for name: String, in element: AXUIElement) -> AXUIElement? {
            if attribute(name, of: element) as? String == text { return element }
            let children = attribute(kAXChildrenAttribute, of: element) as? [AXUIElement] ?? []
            return children.lazy.compactMap { self.element(text, for: name, in: $0) }.first
        }

        private func attribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
            var value: CFTypeRef?
            AXUIElementCopyAttributeValue(element, name as CFString, &value)
            return value
        }

        /// The first scroll view, outermost first, that scrolls vertically.
        private func scrollView(in view: NSView) -> NSScrollView? {
            if let scrollView = view as? NSScrollView,
                (scrollView.documentView?.frame.height ?? 0) > scrollView.frame.height
            {
                return scrollView
            }
            return view.subviews.lazy.compactMap { self.scrollView(in: $0) }.first
        }
    #endif
}
