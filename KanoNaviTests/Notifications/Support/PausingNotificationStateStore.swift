import KanoNaviCore

/// A baseline store that can hold a load after it read the baseline, and a
/// save before it writes one.
actor PausingNotificationStateStore: NotificationStateStore {
    private let pause: CheckpointPause
    private var baseline: NotificationBaseline?

    init(pause: CheckpointPause, baseline: NotificationBaseline?) {
        self.pause = pause
        self.baseline = baseline
    }

    /// The baseline on record, read without pausing.
    var saved: NotificationBaseline? { baseline }

    func load() async -> NotificationBaseline? {
        let loaded = baseline
        await pause.pass(.baselineLoad)
        return loaded
    }

    func save(_ baseline: NotificationBaseline) async {
        await pause.pass(.baselineSave)
        self.baseline = baseline
    }

    func clear() async {
        baseline = nil
    }
}
