import Foundation
import KanoNaviCore

/// Store bonuses that the same pictures show. Stores' bonuses are often
/// photographed together, so the pictures appear once, under all of them.
nonisolated struct WorksStoreBonusGroup: Equatable, Identifiable, Sendable {
    /// The group's position, from zero.
    let id: Int
    let images: [WorksImage]
    private(set) var bonuses: [WorksStoreBonus]

    /// The groups of `bonuses`, in the order their first bonus comes.
    static func groups(of bonuses: [WorksStoreBonus]) -> [WorksStoreBonusGroup] {
        var groups: [WorksStoreBonusGroup] = []
        for bonus in bonuses {
            let files = bonus.images.map(\.url)
            if let index = groups.firstIndex(where: { $0.images.map(\.url) == files }) {
                groups[index].bonuses.append(bonus)
            } else {
                groups.append(WorksStoreBonusGroup(id: groups.count, images: bonus.images, bonuses: [bonus]))
            }
        }
        return groups
    }
}
