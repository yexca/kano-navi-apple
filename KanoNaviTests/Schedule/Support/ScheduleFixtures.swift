import Foundation
import KanoNaviCore

/// Synthetic schedule records, decoded the way the client decodes the API.
enum ScheduleFixtures {
    static let today = JapanDate(year: 2026, month: 11, day: 10)

    static func event(
        id: String,
        startsOn: String,
        startsAt: String? = nil,
        endsAt: String? = nil,
        state: String = "upcoming",
        typeCode: String = "stream",
        activityCode: String? = nil,
        calendarEntries: [[String: Any]]? = nil
    ) throws -> ScheduleEvent {
        let precision = startsAt == nil ? "date" : "exact"
        // As the service does, an activity label stands in for a plain
        // stream's type code.
        let viewTypeCode: String? = activityCode != nil && typeCode == "stream" ? nil : typeCode
        let json: [String: Any] = [
            "id": id,
            "source": "youtube",
            "title": id,
            "startsOn": startsOn,
            "startsAt": startsAt as Any,
            "endsAt": endsAt as Any,
            "timezone": "Asia/Tokyo",
            "timePrecision": precision,
            "eventType": typeCode,
            "provenance": "automatic",
            "cancellationStatus": "none",
            "url": "https://example.com/\(id)",
            "view": [
                "state": state,
                "typeCode": viewTypeCode as Any,
                "activityCode": activityCode as Any,
                "activityContext": activityCode == nil ? "" : "stream",
                "isWork": false,
                "calendarEntries": calendarEntries ?? [
                    ["startsOn": startsOn, "startsAt": startsAt as Any, "timePrecision": precision]
                ],
            ],
        ]
        let data = try JSONSerialization.data(withJSONObject: json)
        return try JSONDecoder.kanoNavi().decode(ScheduleEvent.self, from: data)
    }

    static func month(
        containing date: JapanDate, events: [ScheduleEvent], dayCounts: [JapanDate: Int] = [:],
        adjacent: ArchiveAdjacent = ArchiveAdjacent(), isStale: Bool = false, fetchedAt: Date? = nil
    ) -> ScheduleMonthResult {
        ScheduleMonthResult(
            dates: date.monthGrid, events: events, dayCounts: dayCounts, adjacent: adjacent,
            isStale: isStale, fetchedAt: fetchedAt)
    }
}

/// Answers month loads from a queue of results per month. The last result
/// of a month repeats; a month without results is offline.
actor StubMonthLoader {
    private var responses: [JapanDate: [Result<ScheduleMonthResult, APIError>]]
    private(set) var requests: [JapanDate] = []

    init(_ responses: [JapanDate: [Result<ScheduleMonthResult, APIError>]]) {
        self.responses = responses
    }

    func load(_ month: JapanDate) throws -> ScheduleMonthResult {
        requests.append(month)
        guard var queue = responses[month], let next = queue.first else { throw APIError.offline }
        if queue.count > 1 {
            queue.removeFirst()
            responses[month] = queue
        }
        return try next.get()
    }
}

/// Holds loads until the test opens it, and counts how many entered.
actor LoadGate {
    private(set) var entries = 0
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func enter() async {
        entries += 1
        guard isOpen == false else { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    func open() {
        isOpen = true
        for waiter in waiters {
            waiter.resume()
        }
        waiters.removeAll()
    }
}
