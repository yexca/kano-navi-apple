import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct SceneRoutersTests {
    let routers = SceneRouters()

    @Test func eachWindowKeepsItsOwnTab() {
        let first = routers.makeRouter()
        let second = routers.makeRouter()

        first.selectedTab = .posts
        second.open(.videos)

        #expect(first.selectedTab == .posts)
        #expect(second.selectedTab == .videos)
    }

    @Test func aLaunchRouteOpensInTheWindowItsSceneOpens() {
        let first = routers.makeRouter()

        routers.openAtLaunch(.posts)
        let second = routers.makeRouter()

        #expect(first.selectedTab == .now)
        #expect(second.selectedTab == .posts)
    }

    @Test func aNotificationTapOpensInTheWindowActiveLast() {
        let first = routers.makeRouter()
        let second = routers.makeRouter()
        routers.sceneBecameActive(first)

        routers.open(.videos)

        #expect(first.selectedTab == .videos)
        #expect(second.selectedTab == .now)
    }

    @Test func theLaunchRouteDeliveredBeforeItsWindowOpensOnce() {
        routers.openAtLaunch(.posts)
        routers.open(.posts)
        let router = routers.makeRouter()
        #expect(router.selectedTab == .posts)

        // Nothing waits for another delivery, so a later tap on the same
        // target is applied.
        router.selectedTab = .now
        router.open(.posts)
        #expect(router.selectedTab == .posts)
    }
}
