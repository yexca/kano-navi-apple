import KanoNaviCore
import SwiftUI

extension View {
    /// Runs `action` each time the dashboard store in the environment reads
    /// the service, which shows that the app reaches it, as after a time it
    /// could not. A timeline uses it to read again what it could not read.
    func onServiceReached(perform action: @escaping @MainActor () async -> Void) -> some View {
        modifier(ServiceReachedAction(action: action))
    }
}

/// Follows the dashboard store's reads in its own body, so the view it
/// modifies is not drawn again for each read, which comes every minute.
private struct ServiceReachedAction: ViewModifier {
    let action: @MainActor () async -> Void

    /// Optional so a preview without a session draws the view.
    @Environment(DashboardStore.self) private var dashboard: DashboardStore?

    func body(content: Content) -> some View {
        content
            .onChange(of: reachedAt) { _, reachedAt in
                guard reachedAt != nil else { return }
                Task { await action() }
            }
    }

    /// When the store last read the dashboard from the service, or `nil`
    /// while it shows the copy saved on this device.
    private var reachedAt: Date? {
        dashboard?.source == .network ? dashboard?.fetchedAt : nil
    }
}
