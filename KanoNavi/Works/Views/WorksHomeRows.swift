import KanoNaviCore
import SwiftUI

/// The Works entry on a phone: the way into releases, participation and
/// uploads first, so they are in reach at any text size, then the newest
/// uploads and the works that came out on this day in past years.
struct WorksHomeRows: View {
    let works: WorksResponse
    /// Every upload newest first; empty while neither upload read has a value.
    let uploads: [WorksUploadCard]
    let onThisDay: WorksOnThisDay
    let notice: DocumentNotice?
    let reload: () async -> Void

    /// How many of the newest uploads the entry shows.
    private static let latestCount = 4

    var body: some View {
        List {
            if let notice {
                Section {
                    DocumentStatusNotice(notice: notice, reload: reload)
                }
            }

            Section {
                WorksAreaRow(
                    destination: .releases, title: .Works.areaReleases, systemImage: "opticaldisc",
                    count: works.summary.personal, identifier: "releases")
                WorksAreaRow(
                    destination: .participation, title: .Works.areaParticipation,
                    systemImage: "person.2.wave.2", count: works.summary.participation,
                    identifier: "participation")
                WorksAreaRow(
                    destination: .uploads, title: .Works.areaUploads,
                    systemImage: "play.rectangle.on.rectangle", count: works.summary.uploads,
                    identifier: "uploads")
            } header: {
                WorksSummaryHeader(summary: works.summary)
            }

            if uploads.isEmpty == false {
                Section {
                    WorksLatestUploadsShelf(cards: Array(uploads.prefix(Self.latestCount)))
                        .listRowInsets(EdgeInsets())
                } header: {
                    Text(.Works.latestUploads)
                }
            }

            if onThisDay.entries.isEmpty == false {
                Section {
                    ForEach(onThisDay.entries) { entry in
                        WorksOnThisDayRow(entry: entry)
                    }
                } header: {
                    Text(.Works.onThisDay)
                }
            }
        }
    }
}
