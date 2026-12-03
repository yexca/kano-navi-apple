import Foundation
import Synchronization

@testable import KanoNavi

/// A notification center that records every write when it is made and can
/// hold the caller at a `CheckpointPause`.
nonisolated final class PausingNotificationCenterClient: UserNotificationCenterClient {
    private struct State {
        var added: [LocalNotificationPayload] = []
        var removedIDs: [String] = []
    }

    private let pause: CheckpointPause
    private let pendingIDs: [String]
    private let state = Mutex(State())

    init(pause: CheckpointPause, pendingIDs: [String]) {
        self.pause = pause
        self.pendingIDs = pendingIDs
    }

    var addedIDs: [String] {
        state.withLock { $0.added.map(\.id) }
    }

    var removedIDs: [String] {
        state.withLock { $0.removedIDs }
    }

    func authorizationState() async -> NotificationAuthorizationState {
        await pause.pass(.authorization)
        return .authorized
    }

    func requestAuthorization() async throws -> Bool { true }

    func add(_ payload: LocalNotificationPayload) async throws {
        state.withLock { $0.added.append(payload) }
        await pause.pass(payload.triggerDate == nil ? .alert : .reminder)
    }

    func pendingRequestIdentifiers() async -> [String] {
        await pause.pass(.pendingReminders)
        return pendingIDs
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        state.withLock { $0.removedIDs += identifiers }
    }
}
