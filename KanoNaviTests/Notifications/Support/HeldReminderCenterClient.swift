import Foundation
import Synchronization

@testable import KanoNavi

/// A notification center whose first reminder `add` waits until the test
/// lets it finish. A request turns pending only once its `add` returns, as a
/// request handed to the system can land after the call began. Nothing else
/// waits, so a caller on the main actor runs through it without suspending.
nonisolated final class HeldReminderCenterClient: UserNotificationCenterClient {
    private struct State {
        var pending: [String] = []
        var added: [String] = []
        var authorizationReads = 0
        var pendingReads = 0
        var holdsNextReminder = true
    }

    private let state = Mutex(State())
    private let arrival = TestGate()
    private let release = TestGate()

    /// The pending reminders, in the order they were added.
    var pendingIDs: [String] { state.withLock { $0.pending } }
    /// Every request whose `add` returned, in order.
    var addedIDs: [String] { state.withLock { $0.added } }
    var authorizationReads: Int { state.withLock { $0.authorizationReads } }
    var pendingReads: Int { state.withLock { $0.pendingReads } }

    /// Returns once the first reminder's `add` waits.
    func heldReminderArrived() async throws {
        try await arrival.wait()
    }

    /// Lets the first reminder's `add` finish.
    func finishHeldReminder() async {
        await release.open()
    }

    func authorizationState() async -> NotificationAuthorizationState {
        state.withLock { $0.authorizationReads += 1 }
        return .authorized
    }

    func requestAuthorization() async throws -> Bool { true }

    func add(_ payload: LocalNotificationPayload) async throws {
        let isReminder = payload.triggerDate != nil
        let holds =
            isReminder
            && state.withLock { state in
                defer { state.holdsNextReminder = false }
                return state.holdsNextReminder
            }
        if holds {
            await arrival.open()
            try? await release.wait()
        }
        state.withLock { state in
            state.added.append(payload.id)
            if isReminder {
                state.pending.removeAll { $0 == payload.id }
                state.pending.append(payload.id)
            }
        }
    }

    func pendingRequestIdentifiers() async -> [String] {
        state.withLock { state in
            state.pendingReads += 1
            return state.pending
        }
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        let targets = Set(identifiers)
        state.withLock { $0.pending.removeAll { targets.contains($0) } }
    }
}
