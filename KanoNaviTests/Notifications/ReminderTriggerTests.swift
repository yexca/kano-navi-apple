import Foundation
import KanoNaviCore
import Testing
import UserNotifications

@testable import KanoNavi

/// A reminder's trigger names the instant as a Japan wall-clock time with
/// its zone, so the system fires it at that instant wherever the device is.
struct ReminderTriggerTests {
    private let tokyo = TimeZone(identifier: "Asia/Tokyo")

    @Test(arguments: [
        // 23:59:30 on November 12 in Japan, still the 12th in the Americas.
        ("2099-11-12T14:59:30Z", [2099, 11, 12, 23, 59, 30]),
        // Midnight on November 13 in Japan, the 12th in UTC.
        ("2099-11-12T15:00:00Z", [2099, 11, 13, 0, 0, 0]),
    ])
    func triggerIsTheJapanTimeInTheJapanZone(_ instant: String, _ japanTime: [Int]) throws {
        let date = try #require(ISO8601DateFormatter().date(from: instant))

        let trigger = SystemUserNotificationCenterClient.calendarTrigger(for: date)
        let components = trigger.dateComponents

        #expect(
            [
                components.year, components.month, components.day, components.hour, components.minute,
                components.second,
            ]
                == japanTime.map(Optional.some))
        #expect(components.timeZone == tokyo)
        #expect(components.calendar?.timeZone == tokyo)
        #expect(trigger.repeats == false)
        #expect(trigger.nextTriggerDate() == date)
    }
}
