/// Takes a ``ScheduleMonthStep`` for the View menu's Go to Today, Previous
/// Month and Next Month commands.
///
/// The Schedule screen keeps one instance for as long as it exists and
/// points it at its current action, so the focused value the commands read
/// stays the same object and publishing it does not update the menu each
/// time the screen redraws.
@MainActor
final class ScheduleMonthPaging {
    private var action: @MainActor (ScheduleMonthStep) -> Void = { _ in }

    /// Points the paging at `action`. Called while the screen draws, so it
    /// changes nothing that is observed.
    func update(_ action: @escaping @MainActor (ScheduleMonthStep) -> Void) {
        self.action = action
    }

    func callAsFunction(_ step: ScheduleMonthStep) {
        action(step)
    }
}
