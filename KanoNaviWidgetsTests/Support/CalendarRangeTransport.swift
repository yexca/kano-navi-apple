import Foundation
import KanoNaviCore

/// Serves `/api/calendar` as the service does: one page holding the records
/// whose `startsOn` falls between the request's `from` and `to`, inclusive.
/// It records the ranges asked for.
actor CalendarRangeTransport: APITransport {
    /// The records as a JSON array.
    private let records: Data
    private(set) var ranges: [ClosedRange<String>] = []

    init(records: Data) {
        self.records = records
    }

    func send(_ request: URLRequest) async throws -> TransportResponse {
        let items =
            request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
            .queryItems ?? []
        guard let from = items.first(where: { $0.name == "from" })?.value,
            let to = items.first(where: { $0.name == "to" })?.value
        else { throw URLError(.badURL) }
        ranges.append(from...to)
        let all = try JSONSerialization.jsonObject(with: records) as? [[String: Any]] ?? []
        let inRange = all.filter { record in
            guard let day = record["startsOn"] as? String else { return false }
            return (from...to).contains(day)
        }
        let page: [String: Any] = [
            "events": inRange,
            "scheduleImages": [],
            "adjacent": ["previous": NSNull(), "next": NSNull()],
            "dayCounts": [:],
            "total": inRange.count,
            "page": 1,
            "pageSize": 100,
            "totalPages": 1,
            "hasNext": false,
            "revision": 1,
        ]
        return TransportResponse(data: try JSONSerialization.data(withJSONObject: page), statusCode: 200)
    }
}
