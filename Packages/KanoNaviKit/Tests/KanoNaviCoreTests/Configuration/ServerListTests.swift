import Foundation
import Testing

@testable import KanoNaviCore

struct ServerListTests {
    let japan: ServiceServer
    let mainland: ServiceServer

    init() throws {
        japan = ServiceServer(builtIn: .japan, baseURL: try #require(URL(string: "https://jp.example.com")))
        mainland = ServiceServer(
            builtIn: .mainlandChina, baseURL: try #require(URL(string: "https://cn.example.com")))
    }

    private func url(_ string: String) throws -> URL {
        try #require(URL(string: string))
    }

    @Test func selectsTheDefaultWithoutASavedSelection() {
        let list = ServerList(builtIn: [japan, mainland])
        #expect(list.selected == japan)
    }

    @Test func keepsASavedSelection() {
        let list = ServerList(builtIn: [japan, mainland], selectedID: mainland.id)
        #expect(list.selected == mainland)
    }

    @Test func anUnknownSavedSelectionSelectsTheDefault() {
        let list = ServerList(builtIn: [japan, mainland], selectedID: "custom-gone")
        #expect(list.selected == japan)
    }

    @Test func addsAServerAfterTheBuiltInOnes() throws {
        var list = ServerList(builtIn: [japan, mainland])
        let added = try list.add(name: "  Home  ", baseURL: url("https://home.example.org"))

        #expect(added.name == "Home")
        #expect(added.builtIn == nil)
        #expect(list.all.map(\.id) == [japan.id, mainland.id, added.id])
    }

    @Test func anUnnamedServerIsNamedForItsAddress() throws {
        var list = ServerList(builtIn: [japan])
        let added = try list.add(name: " ", baseURL: url("https://example.org/kano"))
        #expect(added.name == "example.org/kano")
    }

    @Test func refusesAnAddressAlreadyListed() throws {
        var list = ServerList(builtIn: [japan, mainland])
        #expect(throws: ServerListError.duplicate(mainland.id)) {
            try list.add(name: "Copy", baseURL: mainland.baseURL)
        }
    }

    @Test func savedServersRepeatingAnAddressAreDropped() throws {
        let copy = ServiceServer.custom(name: "Copy", baseURL: japan.baseURL)
        let home = ServiceServer.custom(name: "Home", baseURL: try url("https://home.example.org"))
        let list = ServerList(builtIn: [japan], custom: [copy, home, home])
        #expect(list.custom == [home])
    }

    @Test func refusesTheDefaultPortFormOfAnAddressAlreadyListed() throws {
        var list = ServerList(builtIn: [japan, mainland])
        #expect(throws: ServerListError.duplicate(mainland.id)) {
            try list.add(name: "Copy", baseURL: url("https://cn.example.com:443"))
        }
    }

    @Test(arguments: ["https://jp.example.com:443", "https://jp.example.com", "https://JP.example.com/"])
    func findsAListedServerInAnyFormOfItsAddress(address: String) throws {
        let configured = ServiceServer(builtIn: .japan, baseURL: try url("https://jp.example.com/"))
        let list = ServerList(builtIn: [configured, mainland])

        #expect(list.server(at: try url(address)) == configured)
        #expect(list.server(at: try url("https://jp.example.com:8443")) == nil)
    }

    /// Saved by a build that kept the default port, both forms of one
    /// address load as the first, at the address without the port, and the
    /// selection stays on it.
    @Test func savedFormsOfOneAddressMergeIntoTheFirst() throws {
        let withPort = ServiceServer(
            id: "custom-a", name: "home.example.org:443", baseURL: try url("https://home.example.org:443"))
        let withoutPort = ServiceServer(
            id: "custom-b", name: "Home", baseURL: try url("https://home.example.org"))

        let list = ServerList(builtIn: [japan], custom: [withPort, withoutPort], selectedID: withoutPort.id)

        #expect(
            list.custom == [
                ServiceServer(
                    id: "custom-a", name: "home.example.org", baseURL: try url("https://home.example.org"))
            ])
        #expect(list.selectedID == "custom-a")
    }

    @Test func aSavedDefaultPortCopyOfABuiltInServerMergesIntoIt() throws {
        let copy = ServiceServer(
            id: "custom-copy", name: "Mainland", baseURL: try url("https://cn.example.com:443"))

        let list = ServerList(builtIn: [japan, mainland], custom: [copy], selectedID: copy.id)

        #expect(list.custom.isEmpty)
        #expect(list.selected == mainland)
    }

    @Test func removingTheSelectedServerSelectsTheDefault() throws {
        var list = ServerList(builtIn: [japan, mainland])
        let added = try list.add(name: "Home", baseURL: url("https://home.example.org"))
        list.select(added.id)

        list.remove(added.id)

        #expect(list.custom.isEmpty)
        #expect(list.selected == japan)
    }

    @Test func aBuiltInServerCannotBeRemoved() {
        var list = ServerList(builtIn: [japan, mainland], selectedID: mainland.id)
        list.remove(mainland.id)
        #expect(list.all == [japan, mainland])
    }
}
