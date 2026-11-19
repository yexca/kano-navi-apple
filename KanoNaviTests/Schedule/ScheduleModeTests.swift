import Foundation
import SwiftUI
import Testing

@testable import KanoNavi

/// The mode is kept in user defaults and starts as List, and dots give way
/// before "+n" would truncate.
@MainActor
final class ScheduleModeTests {
    private let defaults: UserDefaults
    private let suiteName = "ScheduleModeTests.\(UUID().uuidString)"

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
    }

    deinit {
        UserDefaults().removePersistentDomain(forName: suiteName)
    }

    private var storedMode: AppStorage<ScheduleMode> {
        AppStorage(wrappedValue: ScheduleMode.defaultMode, AppSettings.scheduleModeKey, store: defaults)
    }

    @Test func startsInListWhenNothingIsStored() {
        #expect(ScheduleMode.defaultMode == .list)
        #expect(storedMode.wrappedValue == .list)
    }

    @Test func remembersTheChosenMode() {
        storedMode.wrappedValue = .details

        #expect(defaults.string(forKey: AppSettings.scheduleModeKey) == "details")
        #expect(storedMode.wrappedValue == .details)
    }

    @Test func unknownStoredValueFallsBackToList() {
        defaults.set("agenda", forKey: AppSettings.scheduleModeKey)

        #expect(storedMode.wrappedValue == .list)
    }

    @Test func dotsFitFullCapacityOnStandardCellWidth() {
        #expect(
            ScheduleDayDots.fittingCapacity(
                entryCount: 4, maxCapacity: 4, availableWidth: 48, dotSize: 6) == 4)
        #expect(
            ScheduleDayDots.fittingCapacity(
                entryCount: 6, maxCapacity: 4, availableWidth: 48, dotSize: 6) == 4)
    }

    @Test func dotsDropCountBeforeTruncatingMoreLabel() {
        let fitted = ScheduleDayDots.fittingCapacity(
            entryCount: 6, maxCapacity: 4, availableWidth: 26, dotSize: 6)

        #expect(fitted < 4)
        #expect(fitted >= 1)
        #expect(
            ScheduleDayDots.fittingCapacity(
                entryCount: 6, maxCapacity: 4, availableWidth: 12, dotSize: 6) == 1)
    }
}
