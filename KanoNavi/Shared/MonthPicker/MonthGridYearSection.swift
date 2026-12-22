import SwiftUI

/// One year of the month grid: the year as a heading over its twelve months,
/// all laid out at once.
struct MonthGridYearSection: View {
    let year: MonthGridYear
    let selection: ArchiveMonthKey?
    let unit: MonthPickerUnit
    @Binding var choice: MonthPickerChoice?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MonthGridYearTitle(year: year.year)
            MonthGridYearMonths(year: year, selection: selection, unit: unit, choice: $choice)
        }
    }
}
