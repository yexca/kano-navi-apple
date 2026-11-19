import SwiftUI

/// Sizes a week row: its own height in List, the grid zoom's row height in
/// a grid, scaled with the text. Only this modifier reads the height, so a
/// pinch resizes the rows without redrawing their days.
struct ScheduleWeekHeight: ViewModifier {
    /// The grid's zoom, or `nil` in List.
    let zoom: ScheduleGridZoom?

    @ScaledMetric(relativeTo: .subheadline) private var scale = 1.0

    func body(content: Content) -> some View {
        content
            .frame(height: zoom.map { $0.rowHeight * scale }, alignment: .top)
            .fixedSize(horizontal: false, vertical: zoom == nil)
    }
}
