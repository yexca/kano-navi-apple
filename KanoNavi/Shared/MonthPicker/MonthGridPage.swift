import KanoNaviCore

/// One year of a month grid that shows a year at a time, and the years its
/// arrows move to.
nonisolated struct MonthGridPage: Equatable, Sendable {
    var year: MonthGridYear
    /// The year before, or `nil` at the oldest one.
    var previous: Int?
    /// The year after, or `nil` at the current one.
    var next: Int?

    /// - Parameters:
    ///   - grid: The years to page through; `nil` comes back when it has
    ///     none.
    ///   - browsedYear: The year the arrows moved to. A year outside the
    ///     grid, as after a change of its index, shows the nearest one.
    ///   - selection: The chosen month, whose year shows while no year is
    ///     browsed; without one the newest year shows.
    init?(grid: MonthGrid, browsedYear: Int?, selection: ArchiveMonthKey?) {
        guard let newest = grid.years.first else { return nil }
        // The years run newest first without a gap, so a year's place is its
        // distance from the newest.
        let wanted = browsedYear ?? selection?.first.year ?? newest.year
        let place = min(max(newest.year - wanted, 0), grid.years.count - 1)
        year = grid.years[place]
        previous = place + 1 < grid.years.count ? grid.years[place + 1].year : nil
        next = place > 0 ? grid.years[place - 1].year : nil
    }
}
