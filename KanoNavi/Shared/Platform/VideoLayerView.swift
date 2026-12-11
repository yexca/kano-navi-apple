import AVFoundation
import SwiftUI

#if os(iOS)
    import UIKit
#else
    import AppKit
#endif

/// A player's picture fitted to the view, without the system's playback
/// controls, so the screen showing it keeps its own taps and gestures.
/// Hidden from VoiceOver: the screen describes the video.
struct VideoLayerView {
    let player: AVPlayer
}

#if os(iOS)
    extension VideoLayerView: UIViewRepresentable {
        func makeUIView(context: Context) -> VideoLayerHostView {
            let view = VideoLayerHostView()
            view.playerLayer.videoGravity = .resizeAspect
            view.isAccessibilityElement = false
            view.isUserInteractionEnabled = false
            return view
        }

        func updateUIView(_ view: VideoLayerHostView, context: Context) {
            view.playerLayer.player = player
        }
    }
#else
    extension VideoLayerView: NSViewRepresentable {
        func makeNSView(context: Context) -> VideoLayerHostView {
            let view = VideoLayerHostView()
            view.setAccessibilityElement(false)
            return view
        }

        func updateNSView(_ view: VideoLayerHostView, context: Context) {
            view.playerLayer.player = player
        }
    }
#endif
