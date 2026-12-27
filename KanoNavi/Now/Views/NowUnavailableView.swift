import SwiftUI

/// What Now shows when its first read failed and nothing is saved on this
/// device: why, and Try Again. When the server is the problem, a menu offers
/// the other servers, since nothing else on screen leads to them.
struct NowUnavailableView: View {
    let status: NowStatus
    let retry: () async -> Void

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(status == .serviceNeedsUpdate ? .Now.statusIncompatibleTitle : .Now.unavailableTitle)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
        } description: {
            Text(NowStatusBanner.message(for: status))
        } actions: {
            if status != .serviceNeedsUpdate {
                Button(.Now.retry) {
                    Task { await retry() }
                }
                .buttonStyle(.borderedProminent)
            }
            if status.isServerProblem {
                NowServerMenu()
            }
        }
    }
}

#Preview {
    NowUnavailableView(status: .unreachable) {}
}
