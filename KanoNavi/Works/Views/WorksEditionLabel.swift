import KanoNaviCore
import SwiftUI

/// An edition at a glance: its cover small beside its name, price and what
/// it holds.
struct WorksEditionLabel: View {
    let summary: WorksEditionSummary
    /// Shown for an edition without a cover of its own.
    let releaseCover: WorksImage?
    /// Smaller, with what it holds on one line, for a tile whose page spells
    /// it out.
    var isCompact = false
    /// Checked on its cover.
    var isPicked = false

    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let edition = summary.edition
        HStack(alignment: .top, spacing: isCompact ? 8 : 12) {
            WorksCoverArt(image: edition.covers.first ?? releaseCover, cornerRadius: isCompact ? 5 : 6)
                .frame(width: (isCompact ? 40 : 56) * min(scale, 1.5))
                .overlay(alignment: .bottomTrailing) {
                    if isPicked {
                        Image(systemName: "checkmark.circle.fill")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .tint)
                            .offset(x: 4, y: 4)
                            .accessibilityHidden(true)
                    }
                }
            VStack(alignment: .leading, spacing: 2) {
                WorksEditionName(summary: summary)
                    .font(.subheadline.weight(.semibold))
                    .strikethrough(edition.cancelled)
                if let price = edition.price, price.isEmpty == false {
                    WorksText(price)
                        .font(.footnote)
                }
                if let format = edition.format, format.isEmpty == false {
                    WorksText(format)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(isCompact ? 1 : nil)
                }
            }
            .multilineTextAlignment(.leading)
        }
        .accessibilityElement(children: .combine)
    }
}
