import KanoNaviCore
import SwiftUI

extension View {
    /// An entry's details in a popover anchored to this view, as the wide
    /// Schedule shows them. The system picks the side with room for it: a
    /// fixed side would squeeze it beside Coming Up's column at the window's
    /// edge. It stays a popover on a large iPhone held sideways, where the
    /// wide dashboard also shows.
    func nowEntryPopover(isPresented: Binding<Bool>, event: ScheduleEvent) -> some View {
        popover(isPresented: isPresented) {
            ScheduleEventDetailView(event: event, isPopover: true)
                .presentationCompactAdaptation(.popover)
        }
    }
}
