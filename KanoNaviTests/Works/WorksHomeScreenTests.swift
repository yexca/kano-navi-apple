import Foundation
import KanoNaviCore
import Observation
import SwiftUI
import Testing

@testable import KanoNavi

/// When the Works entry reads its documents, which its navigation stack
/// keeps while the entry comes and goes.
@MainActor
struct WorksHomeScreenTests {
    private let service = StubWorksService()

    @Test func openingTheEntryAgainReadsItsDocumentsAgain() async throws {
        let documents = WorksDocuments(client: try service.client())
        let first = try host(documents)
        #expect(await Eventually.wait { isLoaded(documents) })
        #expect(await service.readCounts == ["works": 1, "upload-list": 1, "uploads": 1])
        first.close()

        let second = try host(documents)
        defer { second.close() }

        #expect(await Eventually.wait { await service.readCounts.values.allSatisfy { $0 == 2 } })
        #expect(await Eventually.wait { isLoaded(documents) })
        #expect(await service.readCounts == ["works": 2, "upload-list": 2, "uploads": 2])
    }

    /// On iOS the entry's task runs again when the screen over it is popped;
    /// a Mac keeps the entry in place and runs it once.
    @Test func comingBackFromAScreenItOpenedReadsNothingAgain() async throws {
        let documents = WorksDocuments(client: try service.client())
        let visit = Visit()
        let hosted = try host(documents, visit: visit)
        defer { hosted.close() }
        #expect(await Eventually.wait { isLoaded(documents) })

        visit.path = [1]
        #expect(await Eventually.wait { visit.isAway })
        // The entry leaves the screen once the push has ended.
        try await Task.sleep(for: .seconds(1))
        visit.path = []
        #expect(await Eventually.wait { visit.isAway == false })
        try await Task.sleep(for: .milliseconds(300))

        #expect(await service.readCounts == ["works": 1, "upload-list": 1, "uploads": 1])
    }

    private func isLoaded(_ documents: WorksDocuments) -> Bool {
        documents.works.phase == .loaded && documents.uploadList.phase == .loaded
            && documents.storedUploads.phase == .loaded
    }

    private func host(_ documents: WorksDocuments, visit: Visit = Visit()) throws -> HostedView {
        try HostedView(EntryStack(documents: documents, visit: visit), size: CGSize(width: 400, height: 700))
    }
}

/// What the test does to the stack around the entry, and sees of it.
@MainActor
@Observable
private final class Visit {
    var path: [Int] = []
    /// Whether the screen the entry opened is on screen.
    @ObservationIgnored var isAway = false
}

private struct EntryStack: View {
    let documents: WorksDocuments
    @Bindable var visit: Visit

    var body: some View {
        NavigationStack(path: $visit.path) {
            WorksHomeScreen(documents: documents)
                .navigationDestination(for: Int.self) { _ in
                    Text(verbatim: "A screen it opens")
                        .onAppear { visit.isAway = true }
                        .onDisappear { visit.isAway = false }
                }
        }
    }
}

/// Answers the three Works documents, empty, and counts the reads of each.
private actor StubWorksService {
    /// The reads by the last part of their path.
    private(set) var readCounts: [String: Int] = [:]

    nonisolated func client() throws -> APIClient {
        try APIClient(
            baseURL: try #require(URL(string: "https://api.example.com")),
            transport: ClosureTransport { request in try await self.answer(request) },
            cache: MemoryResponseCache())
    }

    private func answer(_ request: URLRequest) throws -> TransportResponse {
        let document = try #require(request.url?.lastPathComponent)
        readCounts[document, default: 0] += 1
        let body =
            switch document {
            case "works":
                #"""
                {"updatedAt":"2026-11-07","personal":[],"participation":[],
                "summary":{"personal":0,"participation":0,"uploads":0,"firstYear":2010,"lastYear":2026}}
                """#
            case "upload-list": #"{"updatedAt":"2026-11-07","uploads":[]}"#
            default: #"{"updatedAt":"2026-11-07","revision":1,"uploads":{},"recent":[],"recentTotal":0}"#
            }
        return TransportResponse(data: Data(body.utf8), statusCode: 200)
    }
}
