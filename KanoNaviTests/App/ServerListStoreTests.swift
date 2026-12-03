import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct ServerListStoreTests {
    let defaults: UserDefaults
    let builtIn: [ServiceServer]

    init() throws {
        let suiteName = "com.yexca.kanonavi.tests.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        builtIn = [
            ServiceServer(builtIn: .japan, baseURL: try #require(URL(string: "https://jp.example.com")))
        ]
    }

    @Test func nothingSavedLoadsTheBuiltInServers() {
        let list = ServerListStore(defaults: defaults).load(builtIn: builtIn)
        #expect(list == ServerList(builtIn: builtIn))
    }

    @Test func savedServersAndSelectionLoadAgain() throws {
        let store = ServerListStore(defaults: defaults)
        var list = ServerList(builtIn: builtIn)
        let added = try list.add(name: "Home", baseURL: try #require(URL(string: "https://home.example.org")))
        list.select(added.id)

        store.save(list)

        #expect(store.load(builtIn: builtIn) == list)
    }

    /// A list saved with both forms of one address loads as one server and
    /// keeps the selection on it, so the app reads the same service it read
    /// before and keeps its notification baseline.
    @Test func savedFormsOfOneAddressLoadAsOneSelectedServer() throws {
        let saved = [
            ServiceServer(
                id: "custom-a", name: "Home", baseURL: try #require(URL(string: "https://home.example.org"))),
            ServiceServer(
                id: "custom-b", name: "Home",
                baseURL: try #require(URL(string: "https://home.example.org:443"))),
        ]
        defaults.set(try JSONEncoder().encode(saved), forKey: AppSettings.customServersKey)
        defaults.set("custom-b", forKey: AppSettings.selectedServerKey)

        let list = ServerListStore(defaults: defaults).load(builtIn: builtIn)

        #expect(list.custom.map(\.id) == ["custom-a"])
        #expect(list.selected.baseURL.absoluteString == "https://home.example.org")
    }

    @Test func unreadableSavedServersAreDropped() {
        defaults.set(Data("not json".utf8), forKey: AppSettings.customServersKey)
        defaults.set("custom-gone", forKey: AppSettings.selectedServerKey)

        let list = ServerListStore(defaults: defaults).load(builtIn: builtIn)

        #expect(list.custom.isEmpty)
        #expect(list.selected == builtIn[0])
    }
}
