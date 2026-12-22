/// The page the List mode's month is settling on after a release. It ends
/// once: when its spring does, or before that when a new drag catches it.
nonisolated struct ScheduleMonthSettling {
    /// The month it settles on against the month on screen, -1, 0 or 1, or
    /// `nil` while nothing settles.
    private var direction: Int?
    private var lastPage = 0

    /// Starts settling `direction` months away and returns the page's number.
    mutating func begin(_ direction: Int) -> Int {
        lastPage += 1
        self.direction = direction
        return lastPage
    }

    /// Ends the page that is settling and returns its direction, or `nil`
    /// when none is.
    mutating func end() -> Int? {
        defer { direction = nil }
        return direction
    }

    /// Ends `page` and returns its direction, or `nil` when a drag caught it
    /// and it has ended already.
    mutating func end(_ page: Int) -> Int? {
        page == lastPage ? end() : nil
    }
}
