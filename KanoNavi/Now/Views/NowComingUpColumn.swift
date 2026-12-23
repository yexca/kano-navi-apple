import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// Coming Up beside the spotlight in the wide dashboard: what
/// ``NowComingUpSections`` lists, as an agenda under a heading that counts
/// everything coming up and opens the full schedule. The page leaves the
/// column out when there is nothing to put in it
/// (``NowComingUp/needsColumn(_:notice:)``).
struct NowComingUpColumn: View {
    let model: NowComingUpModel
    /// What the model's range holds, at most ``limit`` entries; `nil` before
    /// anything is read.
    let comingUp: NowComingUp?
    let feedURL: URL?
    let now: Date

    @Environment(AppRouter.self) private var router

    /// How many entries the column holds beside the spotlight.
    static let limit = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NowSectionHeader(
                title: .Now.comingUpHeader, count: comingUp.flatMap { $0.total > 0 ? $0.total : nil },
                countLabel: comingUp.map { .Now.profileUpcomingCount($0.total) },
                seeAllLabel: .Now.seeFullSchedule, seeAll: openSchedule)

            if let notice = model.notice {
                NowComingUpNoticeRow(notice: notice) {
                    Task { await model.reload() }
                }
            }
            if let comingUp {
                entries(comingUp)
            } else if model.notice == nil {
                NowComingUpLoading()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func entries(_ comingUp: NowComingUp) -> some View {
        // When everything coming up is in the spotlight or On Sale, there is
        // nothing to call empty.
        if comingUp.days.isEmpty, comingUp.isAllShownAbove == false {
            NowComingUpEmpty(feedURL: feedURL)
        }
        ForEach(comingUp.days) { day in
            VStack(alignment: .leading, spacing: 4) {
                NowComingUpDayHeader(date: day.date, today: comingUp.today)
                ForEach(day.entries) { entry in
                    NowAgendaButton(entry: entry, now: now)
                }
            }
        }
        if comingUp.recent.isEmpty == false {
            VStack(alignment: .leading, spacing: 4) {
                Text(.Now.recentlyHeader)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(comingUp.recent) { entry in
                    NowAgendaButton(entry: entry, now: now, includesDay: true)
                }
            }
        }
    }

    private func openSchedule() {
        router.selectedTab = .schedule
        router.scheduleFocus = .date(JapanDate.today(at: now))
    }
}
