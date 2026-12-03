import Foundation

/// The servers the app can read and the one it reads: the built-in servers
/// first, then the ones the person added, in the order they were added.
public struct ServerList: Equatable, Sendable {
    /// Never empty; the first is the default.
    public let builtIn: [ServiceServer]
    public private(set) var custom: [ServiceServer]
    public private(set) var selectedID: ServiceServer.ID

    /// - Parameters:
    ///   - builtIn: The built-in servers, the default first. It must not be
    ///     empty.
    ///   - custom: Saved servers the person added, each read at its address
    ///     in the form `ServerAddress.parse` gives. One whose address repeats
    ///     an earlier server's is merged into that server.
    ///   - selectedID: The saved selection; a merged server's selects the
    ///     server it was merged into, and an unknown one the default.
    public init(builtIn: [ServiceServer], custom: [ServiceServer] = [], selectedID: ServiceServer.ID? = nil) {
        precondition(builtIn.isEmpty == false, "A server list needs a built-in server.")
        self.builtIn = builtIn
        var owners: [URL: ServiceServer.ID] = [:]
        for server in builtIn where owners[ServerAddress.normalized(server.baseURL)] == nil {
            owners[ServerAddress.normalized(server.baseURL)] = server.id
        }
        var mergedInto: [ServiceServer.ID: ServiceServer.ID] = [:]
        var kept: [ServiceServer] = []
        for server in custom where server.builtIn == nil {
            let address = ServerAddress.normalized(server.baseURL)
            if let owner = owners[address] {
                mergedInto[server.id] = owner
                continue
            }
            owners[address] = server.id
            kept.append(Self.reading(server, at: address))
        }
        self.custom = kept
        self.selectedID = builtIn[0].id
        if let selectedID {
            select(mergedInto[selectedID] ?? selectedID)
        }
    }

    /// `server` at `address`. A name that was its old address follows it.
    private static func reading(_ server: ServiceServer, at address: URL) -> ServiceServer {
        guard address != server.baseURL else { return server }
        let name = server.name == server.displayAddress ? ServerAddress.display(address) : server.name
        return ServiceServer(id: server.id, name: name, baseURL: address)
    }

    public var all: [ServiceServer] {
        builtIn + custom
    }

    public var selected: ServiceServer {
        all.first { $0.id == selectedID } ?? builtIn[0]
    }

    /// The listed server at `baseURL`, in any form of the address.
    public func server(at baseURL: URL) -> ServiceServer? {
        let address = ServerAddress.normalized(baseURL)
        return all.first { ServerAddress.normalized($0.baseURL) == address }
    }

    /// Selects a listed server; an unknown ID changes nothing.
    public mutating func select(_ id: ServiceServer.ID) {
        guard all.contains(where: { $0.id == id }) else { return }
        selectedID = id
    }

    /// Adds a server and returns it. An empty name becomes the address's
    /// host. An address already listed, in any form, is refused.
    public mutating func add(name: String, baseURL: URL) throws(ServerListError) -> ServiceServer {
        let baseURL = ServerAddress.normalized(baseURL)
        if let existing = server(at: baseURL) {
            throw .duplicate(existing.id)
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let server = ServiceServer.custom(
            name: trimmed.isEmpty ? ServerAddress.display(baseURL) : trimmed,
            baseURL: baseURL
        )
        custom.append(server)
        return server
    }

    /// Removes a server the person added. Removing the selected one selects
    /// the default; a built-in server stays.
    public mutating func remove(_ id: ServiceServer.ID) {
        custom.removeAll { $0.id == id }
        if selectedID == id {
            selectedID = builtIn[0].id
        }
    }
}
