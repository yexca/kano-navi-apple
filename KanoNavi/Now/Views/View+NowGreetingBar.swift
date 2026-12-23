import SwiftUI

extension View {
    /// The Now tab's bar outside the wide dashboard, under Kano's greeting:
    /// the unofficial mark, and when the service last collected data as the
    /// subtitle; blank until its time can be trusted.
    func nowGreetingBar(updatedLine: String? = nil) -> some View {
        navigationSubtitle(Text(verbatim: updatedLine ?? ""))
            .toolbar {
                // A mark, not a control, so the bar's glass behind it is
                // hidden.
                ToolbarItem(placement: .barLeading) {
                    NowUnofficialMark()
                }
                .sharedBackgroundVisibility(.hidden)
            }
    }
}
