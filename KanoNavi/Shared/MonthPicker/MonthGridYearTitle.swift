import SwiftUI

/// The heading over a year of the month grid.
struct MonthGridYearTitle: View {
    let year: Int

    var body: some View {
        Text(year, format: .number.grouping(.never))
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
    }
}
