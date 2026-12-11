@testable import KanoNavi

/// A video that reports to its coordinator the way the real one does: a
/// pause is followed by its report that it stopped.
final class StubCoordinatedVideo: CoordinatedVideo {
    private let coordinator: VideoCoordinator
    private(set) var pauseCount = 0

    init(coordinator: VideoCoordinator) {
        self.coordinator = coordinator
    }

    func pause() {
        pauseCount += 1
        coordinator.didStop(self)
    }
}
