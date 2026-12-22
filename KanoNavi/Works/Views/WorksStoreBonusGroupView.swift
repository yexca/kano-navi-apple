import KanoNaviCore
import SwiftUI

/// Store bonuses pictured together: each store and its item, in as many
/// columns as the width holds, over the pictures.
struct WorksStoreBonusGroupView: View {
    let group: WorksStoreBonusGroup
    /// Read for an uncaptioned image when no item has a name either.
    let fallbackTitle: String
    let open: (WorksImage) -> Void

    @ContentLocaleSetting private var contentLocale
    @ScaledMetric(relativeTo: .body) private var minimumItemWidth: CGFloat = 200

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            WorksTileGrid(minimumTileWidth: minimumItemWidth) {
                ForEach(group.bonuses.enumerated(), id: \.offset) { _, bonus in
                    WorksStoreBonusLabel(bonus: bonus)
                }
            }
            if group.images.isEmpty == false {
                WorksImageStrip(
                    images: group.images,
                    fallbackTitle: group.bonuses.first?.item.resolved(for: contentLocale)?.text
                        ?? fallbackTitle,
                    open: open)
            }
        }
    }
}
