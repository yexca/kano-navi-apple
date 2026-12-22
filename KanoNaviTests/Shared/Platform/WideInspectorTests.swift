#if os(iOS)
    import SwiftUI
    import Testing
    import UIKit

    @testable import KanoNavi

    /// `wideInspector` in the compact layout, where an inspector around the
    /// list, even a hidden one, can freeze the app on a fast scroll to the top.
    @MainActor
    struct WideInspectorTests {
        @Test func compactLayoutPutsNothingBetweenTheNavigationBarAndTheList() throws {
            let hosted = try HostedView(
                NavigationStack {
                    ScrollView {
                        Text(verbatim: "Row")
                    }
                    .wideInspector(isPresented: .constant(true)) {
                        Text(verbatim: "Inspector")
                    }
                    .navigationTitle(Text(verbatim: "Title"))
                }
                .environment(\.horizontalSizeClass, .compact),
                size: CGSize(width: 390, height: 844))
            defer { hosted.close() }

            let list = try #require(firstScrollView(in: hosted.window))
            let owner = try #require(viewController(of: list))
            let navigation = try #require(owner.navigationController)
            #expect(owner === navigation.topViewController)
        }

        private func firstScrollView(in view: UIView) -> UIScrollView? {
            if let scrollView = view as? UIScrollView { return scrollView }
            return view.subviews.lazy.compactMap { firstScrollView(in: $0) }.first
        }

        /// The view controller whose view holds `view` most closely.
        private func viewController(of view: UIView) -> UIViewController? {
            sequence(first: view as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }
                .first
        }
    }
#endif
