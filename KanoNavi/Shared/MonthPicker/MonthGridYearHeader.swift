import SwiftUI

/// The heading of ``MonthGridYearPager``: the year with the arrows beside it,
/// or under it where large text leaves no room.
struct MonthGridYearHeader: View {
    let page: MonthGridPage
    @Binding var browsedYear: Int?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                MonthGridYearTitle(year: page.year.year)
                Spacer(minLength: 0)
                arrows
            }
            VStack(alignment: .leading, spacing: 0) {
                MonthGridYearTitle(year: page.year.year)
                arrows
            }
        }
    }

    private var arrows: some View {
        HStack(spacing: 8) {
            MonthGridYearArrow(
                title: .Archive.previousYear, systemImage: "chevron.left", year: page.previous,
                browsedYear: $browsedYear
            )
            .accessibilityIdentifier("month.previousYear")
            MonthGridYearArrow(
                title: .Archive.nextYear, systemImage: "chevron.right", year: page.next,
                browsedYear: $browsedYear
            )
            .accessibilityIdentifier("month.nextYear")
        }
    }
}
