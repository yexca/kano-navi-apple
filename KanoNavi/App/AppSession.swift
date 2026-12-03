import Foundation
import KanoNaviCore
import Observation

/// The servers the app can read and the services for the selected one.
///
/// Selecting another server builds new services and a new dashboard store
/// for it, and points notifications at it. The screens that read the
/// services start over with the new server's saved copy.
///
/// The dashboard store refreshes while any of the app's scenes is active;
/// each scene reports its phase through `setScene(_:isActive:)`.
@Observable
final class AppSession {
    private(set) var servers: ServerList
    private(set) var services: AppServices
    private(set) var dashboard: DashboardStore
    let notifications: NotificationController

    @ObservationIgnored private let store: ServerListStore
    @ObservationIgnored private let activity: SceneActivity
    @ObservationIgnored private let makeServices: (ServiceServer) -> AppServices
    @ObservationIgnored private let checkTransport: any APITransport

    /// - Parameters:
    ///   - makeNotifications: Builds the notification controller for the
    ///     first server's services.
    ///   - makeServices: Builds the services for a server, at first and
    ///     each time another server is selected.
    ///   - checkTransport: Sends the request that checks a server before it
    ///     is added.
    init(
        configuration: AppConfiguration = .main,
        store: ServerListStore = ServerListStore(),
        makeNotifications: (AppServices) -> NotificationController = {
            NotificationController(client: $0.client, calendar: $0.calendar)
        },
        makeServices: @escaping (ServiceServer) -> AppServices = { AppServices.live(server: $0) },
        checkTransport: any APITransport = URLSessionTransport()
    ) {
        let servers = store.load(builtIn: configuration.builtInServers)
        let services = makeServices(servers.selected)
        let dashboard = Self.makeDashboard(for: services)
        self.servers = servers
        self.services = services
        self.dashboard = dashboard
        self.notifications = makeNotifications(services)
        self.store = store
        self.makeServices = makeServices
        self.checkTransport = checkTransport
        self.activity = SceneActivity(refreshing: dashboard)
    }

    /// Records whether `scene` is active. The dashboard store refreshes while
    /// any scene is.
    func setScene(_ scene: UUID, isActive: Bool) {
        activity.setScene(scene, isActive: isActive)
    }

    /// Reads a listed server instead of the selected one.
    func select(_ id: ServiceServer.ID) {
        let previous = servers.selectedID
        servers.select(id)
        guard servers.selectedID != previous else { return }
        store.save(servers)
        connect()
    }

    /// Confirms that `baseURL` serves a service the app can read, before it
    /// is added.
    func check(_ baseURL: URL) async throws(ServerCheckError) {
        try await ServerCheck.verify(baseURL, transport: checkTransport)
    }

    /// Adds a server and reads it.
    func add(name: String, baseURL: URL) throws(ServerListError) {
        let server = try servers.add(name: name, baseURL: baseURL)
        servers.select(server.id)
        store.save(servers)
        connect()
    }

    /// Removes a server the person added. Removing the selected one reads
    /// the default server.
    func remove(_ id: ServiceServer.ID) {
        let previous = servers.selectedID
        servers.remove(id)
        store.save(servers)
        if servers.selectedID != previous {
            connect()
        }
    }

    private func connect() {
        services = makeServices(servers.selected)
        dashboard = Self.makeDashboard(for: services)
        activity.replaceTarget(with: dashboard)
        notifications.switchService(client: services.client, calendar: services.calendar)
    }

    private static func makeDashboard(for services: AppServices) -> DashboardStore {
        DashboardStore(
            client: services.client,
            stream: services.revisions
        )
    }
}
