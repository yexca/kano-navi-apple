import Foundation
import KanoNaviCore

@testable import KanoNavi

/// Answers video timeline reads from queues of results: one for the month
/// index and one per page query. The last result of a queue repeats; a query
/// without results is offline. A page may wait on a gate first, and
/// may throw an error the results cannot hold, such as `CancellationError`.
actor StubVideoTimelineLoader {
    private var monthResults: [Result<ArchiveMonthIndex, APIError>]
    private var pageResults: [VideoTimelineQuery: [Result<ArchivePage<Video>, APIError>]]
    private var gates: [VideoTimelineQuery: TestGate] = [:]
    private var errors: [VideoTimelineQuery: any Error] = [:]
    private(set) var pageRequests: [VideoTimelineQuery] = []
    private(set) var monthRequests = 0

    init(
        months: [Result<ArchiveMonthIndex, APIError>] = [],
        pages: [VideoTimelineQuery: [Result<ArchivePage<Video>, APIError>]] = [:]
    ) {
        monthResults = months
        pageResults = pages
    }

    func months() throws -> ArchiveMonthIndex {
        monthRequests += 1
        return try next(&monthResults)
    }

    func page(_ query: VideoTimelineQuery) async throws -> ArchivePage<Video> {
        pageRequests.append(query)
        if let gate = gates[query] {
            try await gate.wait()
        }
        if let error = errors[query] {
            throw error
        }
        var queue = pageResults[query] ?? []
        defer { pageResults[query] = queue }
        return try next(&queue)
    }

    func setPage(_ query: VideoTimelineQuery, _ results: [Result<ArchivePage<Video>, APIError>]) {
        pageResults[query] = results
    }

    func clearRequests() {
        pageRequests = []
    }

    func hold(_ query: VideoTimelineQuery, until gate: TestGate) {
        gates[query] = gate
    }

    /// Every later read of `query` throws `error`.
    func fail(_ query: VideoTimelineQuery, with error: any Error) {
        errors[query] = error
    }

    private func next<Value>(_ queue: inout [Result<Value, APIError>]) throws -> Value {
        guard let first = queue.first else { throw APIError.offline }
        if queue.count > 1 {
            queue.removeFirst()
        }
        return try first.get()
    }
}
