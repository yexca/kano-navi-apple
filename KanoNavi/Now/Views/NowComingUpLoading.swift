import SwiftUI

/// Stands in for Coming Up's entries until the first read ends.
struct NowComingUpLoading: View {
    var body: some View {
        HStack(spacing: 8) {
            ProgressView()
            Text(.Now.loading)
                .foregroundStyle(.secondary)
        }
    }
}
