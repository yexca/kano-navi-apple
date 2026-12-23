import SwiftUI

/// The data's status in the wide dashboard's bar: when the service last
/// collected data, after an info symbol. The symbol is an orange warning
/// when the last run failed or something was not read for a day, and the
/// words are the summary when the time is not known. It opens the full
/// detail in a sheet.
struct NowFreshnessButton: View {
    let freshness: NowFreshness
    /// When this device last received the dashboard.
    let fetchedAt: Date?
    let now: Date

    @Environment(\.locale) private var locale
    @State private var showsDetail = false

    var body: some View {
        Button(action: showDetail) {
            // Not a label, which an iPad's bar cuts down to its icon.
            HStack(spacing: 6) {
                Image(systemName: freshness.needsAttention ? "exclamationmark.triangle.fill" : "info.circle")
                    .foregroundStyle(
                        freshness.needsAttention ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary)
                    )
                    .accessibilityHidden(true)
                Text(verbatim: line)
            }
            .font(.subheadline)
        }
        .help(Text(freshness.summary.title))
        .accessibilityValue(Text(freshness.summary.title))
        .accessibilityHint(Text(.Now.freshnessDetailHint))
        .sheet(isPresented: $showsDetail) {
            NowFreshnessSheet(freshness: freshness, fetchedAt: fetchedAt)
        }
    }

    private var line: String {
        if let updated = freshness.updatedLine(now: now, locale: locale) {
            return updated
        }
        var title = freshness.summary.title
        title.locale = locale
        return String(localized: title)
    }

    private func showDetail() {
        showsDetail = true
    }
}
