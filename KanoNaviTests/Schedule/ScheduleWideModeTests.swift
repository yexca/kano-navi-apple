import Foundation
import SwiftUI
import Testing

@testable import KanoNavi

/// The wide layout's mode is kept apart from the phone layout's, starts as
/// Month, and leaves the phone layout's mode as it is.
@MainActor
final class ScheduleWideModeTests {
    private let defaults: UserDefaults
    private let suiteName = "ScheduleWideModeTests.\(UUID().uuidString)"

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
    }

    deinit {
        UserDefaults().removePersistentDomain(forName: suiteName)
    }

    private var storedWideMode: AppStorage<ScheduleWideMode> {
        AppStorage(
            wrappedValue: ScheduleWideMode.defaultMode, AppSettings.scheduleWideModeKey, store: defaults)
    }

    private var storedMode: AppStorage<ScheduleMode> {
        AppStorage(wrappedValue: ScheduleMode.defaultMode, AppSettings.scheduleModeKey, store: defaults)
    }

    @Test func startsInMonthWhenNothingIsStored() {
        #expect(ScheduleWideMode.defaultMode == .month)
        #expect(storedWideMode.wrappedValue == .month)
    }

    @Test func choosingListInTheWideLayoutKeepsThePhoneLayoutsMode() {
        defaults.set(ScheduleMode.details.rawValue, forKey: AppSettings.scheduleModeKey)

        storedWideMode.wrappedValue = .list

        #expect(defaults.string(forKey: AppSettings.scheduleWideModeKey) == "list")
        #expect(storedMode.wrappedValue == .details)
        #expect(AppSettings.scheduleWideModeKey != AppSettings.scheduleModeKey)
    }

    @Test func unknownStoredValueFallsBackToMonth() {
        defaults.set("year", forKey: AppSettings.scheduleWideModeKey)

        #expect(storedWideMode.wrappedValue == .month)
    }
}
