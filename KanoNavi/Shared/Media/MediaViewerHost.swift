import SwiftUI

/// The image viewer a window shows over all of its content, as a Mac's
/// lightbox: `mediaViewerHost()` holds one at the window's root, and the
/// `mediaViewer` modifier of a screen deep in the window shows its viewer in
/// it (`mediaViewerPresentation(item:content:)`).
@Observable
final class MediaViewerHost {
    struct Presentation {
        /// The presenting screen, which alone may hide it.
        let owner: UUID
        let content: AnyView
    }

    private(set) var presentation: Presentation?

    func show(_ content: AnyView, for owner: UUID) {
        presentation = Presentation(owner: owner, content: content)
    }

    func hide(for owner: UUID) {
        if presentation?.owner == owner {
            presentation = nil
        }
    }
}

extension EnvironmentValues {
    /// The window's viewer host; `nil` where the viewer is presented on its
    /// own, as a full-screen cover.
    @Entry var mediaViewerHost: MediaViewerHost?
    /// Closes a viewer shown in a host, where there is no presentation to
    /// dismiss; `nil` elsewhere.
    @Entry var mediaViewerClose: MediaViewerCloseAction?
}

/// Closes a viewer shown in a host. Two are the same when they close the
/// same presenting screen's viewer, so the environment can compare them.
struct MediaViewerCloseAction: Equatable {
    let owner: UUID
    let action: () -> Void

    func callAsFunction() {
        action()
    }

    static func == (lhs: MediaViewerCloseAction, rhs: MediaViewerCloseAction) -> Bool {
        lhs.owner == rhs.owner
    }
}
