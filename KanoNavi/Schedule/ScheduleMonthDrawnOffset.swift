import CoreGraphics

/// Where the List mode's months are drawn now. While they settle this is
/// between the offsets the pager's state goes from and to, and a drag that
/// catches them starts here.
@MainActor
final class ScheduleMonthDrawnOffset {
    private(set) var value: CGFloat = 0

    /// Records an offset. Called while the months draw, so it changes
    /// nothing that is observed.
    func update(_ value: CGFloat) {
        self.value = value
    }
}
