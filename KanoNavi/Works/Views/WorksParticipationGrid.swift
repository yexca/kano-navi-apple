import KanoNaviCore
import SwiftUI

/// The participation works in a wide window: each year's works as a grid
/// of covers under the year, as many abreast as the width holds.
struct WorksParticipationGrid: View {
    let groups: [WorksYearGroup<WorksParticipation>]
    let notice: DocumentNotice?
    let reload: () async -> Void

    @ScaledMetric(relativeTo: .body) private var coverWidth: CGFloat = 150

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                if let notice {
                    DocumentStatusNotice(notice: notice, reload: reload)
                }
                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: 12) {
                        WorksYearHeader(year: group.year, count: group.items.count)
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: coverWidth), spacing: 16, alignment: .top)],
                            alignment: .leading, spacing: 20
                        ) {
                            ForEach(group.items) { work in
                                NavigationLink(value: WorksDestination.participationWork(work.id)) {
                                    WorksParticipationCard(work: work)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("works.participation." + work.id)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
        .refreshableScreen {
            await reload()
        }
    }
}

#Preview {
    NavigationStack {
        WorksParticipationGrid(
            groups: WorksYearGroup.groups(
                of: WorksPreviewData.works.participation, order: .newestFirst, date: \.date),
            notice: nil
        ) {}
    }
    .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
    .frame(width: 900, height: 700)
}
