import Foundation
import Testing

@testable import KanoNavi

@MainActor
struct SceneActivityTests {
    let store = RefreshSpy()
    let activity: SceneActivity
    let first = UUID()
    let second = UUID()

    init() {
        activity = SceneActivity(refreshing: store)
    }

    @Test func aSceneLeavingKeepsTheRefreshWhileAnotherIsActive() {
        activity.setScene(first, isActive: true)
        activity.setScene(second, isActive: true)

        activity.setScene(first, isActive: false)

        #expect(store.isRunning)
        #expect(store.stops == 0)
    }

    @Test func theRefreshStopsOnceNoSceneIsActive() {
        activity.setScene(first, isActive: true)
        activity.setScene(second, isActive: true)
        activity.setScene(first, isActive: false)

        activity.setScene(second, isActive: false)

        #expect(store.isRunning == false)
        #expect(store.stops == 1)
    }

    @Test func theNextStoreStartsWhileASceneIsActive() {
        let next = RefreshSpy()
        activity.setScene(first, isActive: true)

        activity.replaceTarget(with: next)

        #expect(store.isRunning == false)
        #expect(next.isRunning)
    }
}

@MainActor
final class RefreshSpy: LiveRefreshing {
    private(set) var isRunning = false
    private(set) var stops = 0

    func start() {
        isRunning = true
    }

    func stop() {
        isRunning = false
        stops += 1
    }
}
