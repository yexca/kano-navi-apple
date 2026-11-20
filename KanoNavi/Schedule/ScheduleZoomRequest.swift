/// A request for the phone layout's grid to settle on a level chosen from
/// the mode menu, keeping the week at the top in place. Each request is new,
/// so choosing a level again settles again.
nonisolated struct ScheduleZoomRequest: Equatable, Sendable {
    let level: ScheduleGridLevel
    let serial: Int

    /// The next request, for `level`.
    func next(_ level: ScheduleGridLevel) -> Self {
        ScheduleZoomRequest(level: level, serial: serial + 1)
    }
}
