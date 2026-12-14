import SwiftUI

/// One picture of the viewer, fitted to the page: pinch or double tap to
/// zoom, drag to move it while zoomed. A tap on the picture calls `tap`,
/// and one on the page around it `tapAround`.
struct MediaViewerPage: View {
    let source: MediaImageSource
    let label: Text
    /// Set while the picture is zoomed or being pinched, so the viewer
    /// stops turning pages and closing on a drag.
    @Binding var isZoomed: Bool
    let tap: () -> Void
    let tapAround: () -> Void

    @State private var zoom = MediaViewerZoom()
    @State private var pinchStart: MediaViewerZoom?
    @State private var panStart: MediaViewerZoom?
    @State private var contentSize = CGSize.zero
    @State private var containerSize = CGSize.zero

    /// The page's coordinate space, which a double tap on the picture is
    /// measured in.
    private static let space = "MediaViewerPage"

    var body: some View {
        MediaImage(source, label: label)
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { size in
                contentSize = size
            }
            // On the picture alone, so a tap around it is not held back
            // waiting to see whether a second tap follows.
            .contentShape(.rect)
            .onTapGesture(count: 2, coordinateSpace: .named(Self.space), perform: doubleTap)
            .scaleEffect(zoom.scale)
            .offset(zoom.offset)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
            .coordinateSpace(.named(Self.space))
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { size in
                containerSize = size
            }
            .onTapGesture(coordinateSpace: .local) { location in
                if pictureFrame.contains(location) {
                    tap()
                } else {
                    tapAround()
                }
            }
            .gesture(pinch)
            .simultaneousGesture(pan, isEnabled: zoom.isZoomed)
            .onChange(of: zoom.isZoomed || pinchStart != nil) { _, zoomed in
                isZoomed = zoomed
            }
            .accessibilityElement(children: .combine)
            .accessibilityZoomAction(zoomForAccessibility)
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStart ?? zoom
                pinchStart = start
                zoom = start.magnified(by: value.magnification, around: fromCenter(value.startLocation))
            }
            .onEnded { _ in
                pinchStart = nil
                settle(zoom)
            }
    }

    private var pan: some Gesture {
        DragGesture()
            .onChanged { value in
                guard pinchStart == nil else { return }
                let start = panStart ?? zoom
                panStart = start
                zoom = start.moved(by: value.translation)
            }
            .onEnded { value in
                guard let start = panStart else { return }
                panStart = nil
                // Carry on where the finger was heading.
                settle(start.moved(by: value.predictedEndTranslation))
            }
    }

    private func doubleTap(at location: CGPoint) {
        withAnimation(.snappy(duration: 0.3)) {
            zoom = zoom.toggled(at: fromCenter(location), content: contentSize, container: containerSize)
        }
    }

    private func zoomForAccessibility(_ action: AccessibilityZoomGestureAction) {
        let factor: CGFloat = action.direction == .zoomIn ? 1.5 : 1 / 1.5
        settle(zoom.magnified(by: factor, around: .zero))
    }

    private func settle(_ target: MediaViewerZoom) {
        withAnimation(.snappy(duration: 0.3)) {
            zoom = target.settled(content: contentSize, container: containerSize)
        }
    }

    /// Where the picture is drawn on the page, zoomed and moved.
    private var pictureFrame: CGRect {
        let width = contentSize.width * zoom.scale
        let height = contentSize.height * zoom.scale
        return CGRect(
            x: (containerSize.width - width) / 2 + zoom.offset.width,
            y: (containerSize.height - height) / 2 + zoom.offset.height, width: width, height: height)
    }

    /// A point of the page measured from the page's center.
    private func fromCenter(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - containerSize.width / 2, y: point.y - containerSize.height / 2)
    }
}
