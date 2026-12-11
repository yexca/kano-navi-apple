import AVFoundation
import KanoNaviCore
import Observation
import VideoToolbox

/// The playback of one video file the service keeps: nothing is fetched
/// until the person asks to play it, or a GIF's page shows.
///
/// It reports to a `VideoCoordinator` when it starts and stops, so
/// only one video plays and the audio session is given back afterwards.
@Observable
final class VideoPlayback: CoordinatedVideo {
    /// Where the playback stands.
    enum Phase: Equatable {
        /// Not started: the cover and a play button.
        case poster
        /// The file is being opened.
        case preparing
        /// The player is on screen, playing or paused.
        case playing
        /// The file could not be opened.
        case failed
    }

    private(set) var phase = Phase.poster
    private(set) var player: AVPlayer?
    /// Whether the player on screen stands still: paused, ended or not yet
    /// started.
    private(set) var isPaused = true
    /// Width over height of the picture, read from the stream: the API
    /// does not state a video's size.
    private(set) var aspectRatio: CGFloat = VideoGeometry.defaultAspectRatio

    /// Counts the starts and the withdrawals, so a file that finishes
    /// opening after the person left it is not played.
    private var attempt = 0
    /// Whether the file loops without sound, as a GIF does.
    private var loops = false
    /// Whom this video told that it plays.
    @ObservationIgnored private weak var coordinator: VideoCoordinator?
    /// Replays a looping file from its start.
    @ObservationIgnored private var looper: AVPlayerLooper?
    /// Watches the player for a pause, a resume or the end of the file,
    /// which also come from the player's own controls.
    @ObservationIgnored private var statusObservation: NSKeyValueObservation?

    /// Opens the file, sizes the player from its video track and plays.
    /// A file whose picture this device cannot decode fails, as one that
    /// cannot be opened does, and so does an address that is not HTTPS.
    /// App Transport Security, which the app never relaxes, keeps every
    /// redirect of the stream on HTTPS too. A player already on screen
    /// plays on, from the start once it has ended.
    ///
    /// - Parameter loops: Plays the file over and over without sound, and
    ///   leaves other apps' audio playing, as a GIF does.
    func play(_ url: URL, with coordinator: VideoCoordinator, loops: Bool = false) async {
        if phase == .playing, let player {
            await resume(player, with: coordinator)
            return
        }
        guard phase == .poster || phase == .failed else { return }
        guard RedirectPolicy.isHTTPS(url) else {
            phase = .failed
            return
        }
        attempt += 1
        let attempt = attempt
        phase = .preparing
        self.loops = loops
        Self.registerSupplementalDecoders()
        let asset = AVURLAsset(url: url)
        do {
            var isPlayable = try await asset.load(.isPlayable)
            if isPlayable, let track = try await asset.loadTracks(withMediaType: .video).first {
                let (size, transform, isDecodable) = try await track.load(
                    .naturalSize, .preferredTransform, .isDecodable)
                isPlayable = isDecodable
                aspectRatio =
                    VideoGeometry.aspectRatio(naturalSize: size, transform: transform) ?? aspectRatio
            }
            guard attempt == self.attempt else { return }
            guard isPlayable else {
                phase = .failed
                return
            }
            // Pauses the video that plays and takes the audio session, so
            // this one sounds even with the ring switch off, or a muted one
            // mixes with other apps' audio.
            self.coordinator = coordinator
            await coordinator.willPlay(self, withSound: loops == false)
            guard attempt == self.attempt else {
                coordinator.didStop(self)
                return
            }
            let item = AVPlayerItem(asset: asset)
            let player: AVPlayer
            if loops {
                let queue = AVQueuePlayer()
                looper = AVPlayerLooper(player: queue, templateItem: item)
                player = queue
                player.isMuted = true
            } else {
                player = AVPlayer(playerItem: item)
            }
            self.player = player
            observe(player)
            phase = .playing
            player.play()
        } catch {
            guard attempt == self.attempt else { return }
            phase = .failed
        }
    }

    /// Plays a paused player again, from the start once it has ended.
    private func resume(_ player: AVPlayer, with coordinator: VideoCoordinator) async {
        self.coordinator = coordinator
        await coordinator.willPlay(self, withSound: loops == false)
        if let item = player.currentItem, item.currentTime() >= item.duration, item.duration.isNumeric {
            await player.seek(to: .zero)
        }
        player.play()
    }

    /// Some archived copies are VP9, which the system decodes only for an
    /// app that asks for it, and only from iOS 26.2. Before that such a copy
    /// is not playable and the video says so.
    private static func registerSupplementalDecoders() {
        if #available(iOS 26.2, *) {
            VTRegisterSupplementalVideoDecoderIfAvailable(kCMVideoCodecType_VP9)
        }
    }

    /// Pauses when the video leaves the screen or another one starts. A
    /// file still being opened goes back to its cover and does not start.
    func pause() {
        if phase == .preparing {
            attempt += 1
            phase = .poster
        }
        player?.pause()
        // Told here as well as from the player's status: the view that
        // owns this video may be gone before the status arrives.
        coordinator?.didStop(self)
    }

    /// Tells the coordinator when the player stops or plays again.
    private func observe(_ player: AVPlayer) {
        statusObservation = player.observe(\.timeControlStatus) { [weak self] player, _ in
            let isPaused = player.timeControlStatus == .paused
            Task { @MainActor [weak self] in
                self?.playerChanged(isPaused: isPaused)
            }
        }
    }

    private func playerChanged(isPaused: Bool) {
        self.isPaused = isPaused
        guard let coordinator else { return }
        if isPaused {
            coordinator.didStop(self)
        } else {
            coordinator.didResume(self)
        }
    }
}
