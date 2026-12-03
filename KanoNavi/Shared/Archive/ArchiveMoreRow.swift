import SwiftUI

/// The end of a loaded archive month: reads the next page when it appears,
/// and offers to try again when that read failed.
struct ArchiveMoreRow: View {
    /// Changes whenever a read of a next page ends, whatever its result. The
    /// next page is read again then while the row is still on screen, so a
    /// read skipped because another one ran is tried once that one has
    /// ended, even when it listed no new items.
    let finishedReads: Int
    let isLoading: Bool
    let failed: Bool
    let loadMore: () async -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if failed {
                Label {
                    Text(.Archive.loadMoreFailed)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                .font(.subheadline)
                Button(.Archive.retry, systemImage: "arrow.clockwise", action: retry)
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.borderless)
                    .disabled(isLoading)
            } else {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(.Archive.loadingMore)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: finishedReads * 2 + (failed ? 1 : 0)) {
            if failed == false {
                await loadMore()
            }
        }
    }

    private func retry() {
        Task { await loadMore() }
    }
}
