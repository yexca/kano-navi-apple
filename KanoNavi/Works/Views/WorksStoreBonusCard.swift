import KanoNaviCore
import SwiftUI

/// The store bonuses of a release as a card across a wide window.
struct WorksStoreBonusCard: View {
    let bonuses: [WorksStoreBonus]
    /// The release has several editions, and these bonuses come with any.
    let isForAnyEdition: Bool
    /// The release's title, read for an uncaptioned image of an unnamed item.
    let releaseTitle: String
    let open: (WorksImage) -> Void

    var body: some View {
        WorksDetailCard(
            title: Text(.Works.storeBonuses), footer: isForAnyEdition ? Text(.Works.anyEdition) : nil
        ) {
            ForEach(WorksStoreBonusGroup.groups(of: bonuses)) { group in
                if group.id > 0 {
                    Divider()
                }
                WorksStoreBonusGroupView(group: group, fallbackTitle: releaseTitle, open: open)
            }
        }
    }
}
