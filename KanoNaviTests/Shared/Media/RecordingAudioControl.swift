import Synchronization

@testable import KanoNavi

/// Records what the videos asked of the audio session, in order.
nonisolated final class RecordingAudioControl: VideoAudioControl {
    private let recorded = Mutex<[AudioControlCall]>([])

    var calls: [AudioControlCall] {
        recorded.withLock { $0 }
    }

    func prepareForPlayback(withSound: Bool) async {
        recorded.withLock { $0.append(withSound ? .prepare : .prepareMuted) }
    }

    func releaseAfterPlayback() async {
        recorded.withLock { $0.append(.release) }
    }
}
