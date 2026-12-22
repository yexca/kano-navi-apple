import SwiftUI

/// Facts on a card of a wide window: the names in a column of their own, so
/// the values line up and a long one wraps beside its name.
struct WorksFactTable: View {
    let facts: [WorksFact]

    @ScaledMetric(relativeTo: .footnote) private var nameWidth: CGFloat = 76

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(facts) { fact in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(WorksFactRow.title(for: fact.kind))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(width: nameWidth, alignment: .leading)
                    WorksFactValue(fact: fact)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
