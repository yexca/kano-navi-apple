import SwiftUI

/// A page of the viewer whose picture is a video's still: the still until
/// the video plays, then the video, fitted to the page. A tap shows or
/// hides the viewer's bars, as on a picture's page; the page does not zoom.
///
/// - A video waits for its play button, which stays while it is paused or
///   has ended; while it plays, a pause button shows with the bars.
/// - A looping video, a GIF, plays muted as soon as its page shows, unless
///   the system is set not to play animated images: then it waits for its
///   play button too.
/// - Turning to another page, or closing the viewer, pauses the video.
struct MediaViewerVideoPage: View {
    let video: MediaVideo
    let still: MediaImageSource
    let label: Text
    /// Whether the page is the one the viewer shows.
    let isCurrent: Bool
    /// Whether the viewer's bars show, and with them the pause button.
    let showsControls: Bool
    let tap: () -> Void

    @State private var playback = VideoPlayback()
    @Environment(\.videoCoordinator) private var coordinator
    @Environment(\.accessibilityPlayAnimatedImages) private var playsAnimatedImages
    @ScaledMetric(relativeTo: .title) private var scaledDiameter = 64

    /// The play button's diameter, growing with Dynamic Type up to a limit
    /// that still leaves the still in view.
    private var diameter: CGFloat { min(scaledDiameter, 96) }

    var body: some View {
        picture
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture(perform: tap)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isImage)
            .overlay {
                control
            }
            .onChange(of: isCurrent, initial: true) { _, isCurrent in
                if isCurrent == false {
                    playback.pause()
                } else if video.loops, playsAnimatedImages {
                    play()
                }
            }
            .onDisappear(perform: playback.pause)
    }

    @ViewBuilder private var picture: some View {
        if playback.phase == .playing, let player = playback.player {
            VideoLayerView(player: player)
                .aspectRatio(playback.aspectRatio, contentMode: .fit)
        } else {
            MediaImage(still, label: label)
        }
    }

    @ViewBuilder private var control: some View {
        switch playback.phase {
        case .preparing:
            ProgressView()
                .controlSize(.large)
                .tint(.white)
                .accessibilityLabel(Text(.Media.videoPreparing))
        case .failed:
            Label {
                Text(.Media.videoFailed)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.black.opacity(0.6), in: .capsule)
        case .poster:
            if video.loops == false || playsAnimatedImages == false {
                button(.Media.videoPlay, systemImage: "play.fill", action: play)
            }
        case .playing:
            if playback.isPaused {
                button(.Media.videoPlay, systemImage: "play.fill", action: play)
            } else if showsControls, video.loops == false {
                button(.Media.videoPause, systemImage: "pause.fill", action: playback.pause)
            }
        }
    }

    private func button(
        _ title: LocalizedStringResource, systemImage: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label {
                Text(title)
            } icon: {
                Image(systemName: systemImage)
            }
            .labelStyle(.iconOnly)
            .font(.system(size: diameter * 0.4, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: diameter, height: diameter)
            .background(.black.opacity(0.55), in: .circle)
            .overlay {
                Circle()
                    .stroke(.white.opacity(0.7), lineWidth: 1.5)
            }
            .contentShape(.circle)
        }
        .buttonStyle(.plain)
    }

    private func play() {
        Task { await playback.play(video.url, with: coordinator, loops: video.loops) }
    }
}
