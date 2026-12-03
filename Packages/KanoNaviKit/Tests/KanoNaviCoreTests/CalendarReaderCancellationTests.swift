import Foundation
import Testing

@testable import KanoNaviCore

/// A cancelled read is cancelled: it never falls back to the range's own
/// cached pages, which would pass it off as a stale success.
struct CalendarReaderCancellationTests {
    private let baseURL = "https://api.example.com"
    private let day = JapanDate(year: 2026, month: 11, day: 10)
    private let cache = MemoryResponseCache()

    /// Every read that may fall back to the range's own cached pages.
    enum Read: CaseIterable, Sendable {
        case readResult, widgetRange, month
    }

    /// The ways a transport reports a cancelled request.
    enum Cancellation: CaseIterable, Sendable {
        case cancellationError, cancelledURLError, cancelledWhileFailing
    }

    private func range(_ read: Read) throws -> ClosedRange<JapanDate> {
        switch read {
        case .readResult, .widgetRange: day...day.addingDays(13)
        case .month: try #require(day.monthGrid.first)...(try #require(day.monthGrid.last))
        }
    }

    /// Caches one complete page of `range`, as an earlier read would have.
    private func seed(_ range: ClosedRange<JapanDate>) async throws {
        let body = try JSONSerialization.data(withJSONObject: [
            "events": [], "total": 0, "page": 1, "pageSize": 100, "totalPages": 1, "hasNext": false,
            "revision": 1,
        ])
        let key =
            "\(baseURL)/api/calendar?from=\(range.lowerBound.rawValue)&to=\(range.upperBound.rawValue)"
            + "&page=1&pageSize=100"
        await cache.save(CachedResponse(body: body, etag: nil, fetchedAt: Date()), key: key)
    }

    private func reader(_ cancellation: Cancellation) throws -> CalendarReader {
        let transport = ClosureTransport { _ in
            switch cancellation {
            case .cancellationError:
                throw CancellationError()
            case .cancelledURLError:
                throw URLError(.cancelled)
            case .cancelledWhileFailing:
                withUnsafeCurrentTask { $0?.cancel() }
                throw URLError(.notConnectedToInternet)
            }
        }
        return CalendarReader(
            client: try APIClient(
                baseURL: try #require(URL(string: baseURL)), transport: transport, cache: cache))
    }

    @Test(arguments: Read.allCases, Cancellation.allCases)
    func aCancelledReadIsNotAnsweredWithTheRangesCachedPages(
        _ read: Read, _ cancellation: Cancellation
    ) async throws {
        let range = try range(read)
        try await seed(range)
        let reader = try reader(cancellation)
        // The cached range is complete, so any failure but cancellation
        // would be answered with it.
        try #require(await reader.cachedResult(from: range.lowerBound, to: range.upperBound) != nil)

        let task = Task {
            switch read {
            case .readResult: _ = try await reader.readResult(from: range.lowerBound, to: range.upperBound)
            case .widgetRange: _ = try await reader.widgetRange(today: day)
            case .month: _ = try await reader.month(containing: day)
            }
        }

        await #expect(throws: APIError.cancelled) { try await task.value }
    }
}
