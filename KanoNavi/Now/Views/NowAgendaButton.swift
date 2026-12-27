import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One entry of the wide dashboard's Coming Up. Clicking it opens the
/// entry's details in a popover anchored to it; the pointer highlights it.
struct NowAgendaButton: View {
    let entry: NowEntry
    let now: Date
    /// Whether the row names its date, where no day header does.
    var includesDay = false

    @AppStorage(AppSettings.contentLanguageKey) private var contentLanguage: ContentLanguage = .system
    @State private var showsDetail = false
    @State private var isHovered = false

    /// The highlight's space around the row, which keeps the row's own edge
    /// in line with the headings.
    private static let inset: CGFloat = 8

    var body: some View {
        Button {
            showsDetail = true
        } label: {
            EventAgendaRow(
                event: entry.event, entry: entry.calendarEntry, contentLanguage: contentLanguage, now: now,
                includesDay: includesDay
            )
            .padding(Self.inset)
            .background(
                isHovered ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 8)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -Self.inset)
        .onHover { isHovered = $0 }
        .nowEntryPopover(isPresented: $showsDetail, event: entry.event)
    }
}
