import SwiftUI

/// The heading of a shelf on the wide Works entry: the area's name and how
/// many items it holds, with See All opening the whole area.
struct WorksShelfHeader: View {
    let title: LocalizedStringResource
    let count: Int
    let destination: WorksDestination
    /// Names the See All link for UI tests.
    let identifier: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.title2.bold())
                Text(count, format: .number)
                    .font(.title3)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 12)
            NavigationLink(value: destination) {
                Text(.Works.seeAll)
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("works.area." + identifier)
        }
    }
}
