import SwiftUI

/// An arrow of ``MonthGridYearPager`` that shows another year of the grid;
/// off while there is none that way.
struct MonthGridYearArrow: View {
    let title: LocalizedStringResource
    let systemImage: String
    /// The year it shows, or `nil` at the end of the grid.
    let year: Int?
    @Binding var browsedYear: Int?

    var body: some View {
        Button(title, systemImage: systemImage, action: showYear)
            .roundIconButtonStyle()
            .help(Text(title))
            .disabled(year == nil)
    }

    private func showYear() {
        guard let year else { return }
        browsedYear = year
    }
}
