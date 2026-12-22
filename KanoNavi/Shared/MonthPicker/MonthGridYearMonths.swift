import SwiftUI

/// The twelve months of one year of the month grid, four to a row, or two at
/// accessibility text sizes. Each month is identified by its key, so the grid
/// can scroll to it.
struct MonthGridYearMonths: View {
    let year: MonthGridYear
    let selection: ArchiveMonthKey?
    let unit: MonthPickerUnit
    @Binding var choice: MonthPickerChoice?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(rows, id: \.first?.id) { row in
                GridRow {
                    ForEach(row) { cell in
                        MonthGridCellButton(
                            cell: cell, isSelected: cell.month == selection, unit: unit, choice: $choice
                        )
                        .id(cell.month)
                    }
                }
            }
        }
    }

    /// The months in rows of four, or two at accessibility text sizes.
    private var rows: [[MonthGridCell]] {
        let count = dynamicTypeSize.isAccessibilitySize ? 2 : 4
        return stride(from: 0, to: year.months.count, by: count).map {
            Array(year.months[$0..<min($0 + count, year.months.count)])
        }
    }
}
