import KanoNaviCore
import SwiftUI

/// A named fact as a row: its name small above its value, so long catalog
/// numbers and label names wrap at any text size.
struct WorksFactRow: View {
    let fact: WorksFact

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Self.title(for: fact.kind))
                .font(.footnote)
                .foregroundStyle(.secondary)
            WorksFactValue(fact: fact)
        }
        .accessibilityElement(children: .combine)
    }

    /// The name of a fact.
    nonisolated static func title(for kind: WorksFact.Kind) -> LocalizedStringResource {
        switch kind {
        case .label: .Works.factLabel
        case .catalog: .Works.factCatalog
        case .price: .Works.factPrice
        case .format: .Works.factFormat
        case .packaging: .Works.factPackaging
        case .released: .Works.factReleased
        case .jan: .Works.factJan
        case .event: .Works.factEvent
        }
    }
}
