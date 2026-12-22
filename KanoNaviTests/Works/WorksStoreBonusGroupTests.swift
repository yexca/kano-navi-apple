import KanoNaviCore
import Testing

@testable import KanoNavi

/// Which store bonuses share one showing of their pictures.
struct WorksStoreBonusGroupTests {
    @Test func bonusesPicturedTogetherAreOneGroup() throws {
        let together = WorksFixtures.image("bonuses.jpg")
        let release = try WorksFixtures.release(
            id: "r", date: "2020-03-04",
            storeBonuses: [
                WorksFixtures.storeBonus("Store A", images: [together]),
                WorksFixtures.storeBonus("Store B"),
                WorksFixtures.storeBonus("Store C", images: [together]),
                WorksFixtures.storeBonus("Store D", images: [together, WorksFixtures.image("other.jpg")]),
                WorksFixtures.storeBonus("Store E"),
            ])

        let groups = WorksStoreBonusGroup.groups(of: release.storeBonuses)

        #expect(
            groups.map { $0.bonuses.map(\.store.en) } == [
                ["Store A", "Store C"], ["Store B", "Store E"], ["Store D"],
            ])
        #expect(groups.map(\.images.count) == [1, 0, 2])
        #expect(groups.map(\.id) == [0, 1, 2])
    }
}
