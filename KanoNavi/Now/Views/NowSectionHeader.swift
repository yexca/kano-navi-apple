import SwiftUI

/// The heading of a section of the wide dashboard, as a shelf's in Works:
/// the name, how many there are, and See All at its end.
struct NowSectionHeader: View {
    let title: LocalizedStringResource
    /// How many there are; `nil` leaves the number out.
    var count: Int?
    /// What the count means, for VoiceOver and the pointer's tooltip.
    var countLabel: LocalizedStringResource?
    /// What See All opens, for VoiceOver and the pointer's tooltip.
    var seeAllLabel: LocalizedStringResource?
    /// Opens all of the section's items; `nil` leaves See All out.
    var seeAll: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            if let count {
                Text(count, format: .number)
                    .font(.title3)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(countLabel.map { Text($0) } ?? Text(count, format: .number))
                    .help(countLabel.map { Text($0) } ?? Text(verbatim: ""))
            }
            Spacer(minLength: 8)
            if let seeAll {
                Button(action: seeAll) {
                    Text(.Works.seeAll)
                }
                .buttonStyle(.borderless)
                .accessibilityHint(seeAllLabel.map { Text($0) } ?? Text(verbatim: ""))
                .help(seeAllLabel.map { Text($0) } ?? Text(verbatim: ""))
            }
        }
    }
}
