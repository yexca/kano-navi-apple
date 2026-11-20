import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One entry in the wide layout's List mode, drawn as the phone layout's
/// List row (see ``ScheduleDayEntryRow``). Clicking it opens its details in
/// a popover anchored to it; the pointer highlights it, a tooltip names its
/// sale mark, full title and time, and its context menu offers its details, links and
/// Copy Link.
struct ScheduleWideAgendaRow: View {
    let event: ScheduleEvent
    let row: ScheduleDayRowModel

    @Environment(\.locale) private var locale
    @State private var showsDetail = false
    @State private var isHovered = false

    var body: some View {
        Button {
            showsDetail = true
        } label: {
            ScheduleDayEntryRow(row: row)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    isHovered ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 8)
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(Text(verbatim: ScheduleWideEntryLine.summary(of: row, locale: locale)))
        .contextMenu {
            ScheduleEntryMenu(event: event) {
                showsDetail = true
            }
        }
        .popover(isPresented: $showsDetail, arrowEdge: .leading) {
            ScheduleEventDetailView(event: event, isPopover: true)
        }
    }
}
