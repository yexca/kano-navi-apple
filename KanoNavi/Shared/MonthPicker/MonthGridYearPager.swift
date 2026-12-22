import KanoNaviCore
import SwiftUI

/// The month grid a year at a time, with arrows to the year before and after.
///
/// For a grid that stays on screen beside its timeline: a Mac lays the whole
/// tab out again each time it comes back to the front, and every month of an
/// archive, some two hundred buttons, took most of that time.
struct MonthGridYearPager: View {
    let grid: MonthGrid
    let selection: ArchiveMonthKey?
    let unit: MonthPickerUnit
    @Binding var choice: MonthPickerChoice?
    /// The year the arrows moved to, or `nil` for the selection's year.
    @Binding var browsedYear: Int?

    var body: some View {
        if let page = MonthGridPage(grid: grid, browsedYear: browsedYear, selection: selection) {
            VStack(alignment: .leading, spacing: 8) {
                MonthGridYearHeader(page: page, browsedYear: $browsedYear)
                MonthGridYearMonths(year: page.year, selection: selection, unit: unit, choice: $choice)
            }
        }
    }
}

#Preview {
    @Previewable @State var choice: MonthPickerChoice?
    @Previewable @State var browsedYear: Int?
    let index = ArchiveMonthIndex(
        months: [
            .init(month: "2024-11", total: 3, counts: [:]), .init(month: "2025-02", total: 41, counts: [:]),
            .init(month: "2026-10", total: 12, counts: [:]),
        ], isFromCache: false, fetchedAt: .now)
    MonthGridYearPager(
        grid: MonthGrid(index: index, today: .today), selection: nil, unit: .posts, choice: $choice,
        browsedYear: $browsedYear
    )
    .padding()
    .frame(width: 270)
}
