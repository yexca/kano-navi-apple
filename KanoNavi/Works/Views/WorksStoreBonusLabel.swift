import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// A store's bonus for buying a release or edition: the store over the item.
struct WorksStoreBonusLabel: View {
    let bonus: WorksStoreBonus

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label {
                WorksText(bonus.store)
            } icon: {
                Image(systemName: "storefront")
            }
            .labelStyle(.compact)
            .font(.footnote)
            .foregroundStyle(.secondary)
            WorksText(bonus.item)
        }
        .accessibilityElement(children: .combine)
    }
}
