import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The Coming Up section: the next entries of the next two weeks under day
/// headers, without the spotlight's entry and the sales On Sale lists,
/// ending with a link to the full schedule. When nothing is coming up it
/// says so, offers the calendar subscription and lists the most recently
/// ended entries under "Recently"; when all that is coming up is in the
/// spotlight or On Sale, the section is left out
/// (``NowComingUp/needsColumn(_:notice:)``). See ``NowComingUp``.
struct NowComingUpSections: View {
    let model: NowComingUpModel
    /// The dashboard's events, for the live and in-progress entries the range
    /// lacks and the recently ended entries.
    let dashboardEvents: [ScheduleEvent]
    /// The spotlight's event, left out of the list.
    let shownAbove: NowComingUp.ShownAbove
    let feedURL: URL?
    let now: Date
    /// Opens an entry's details.
    let open: (ScheduleEvent) -> Void

    @Environment(AppRouter.self) private var router
    @AppStorage(AppSettings.contentLanguageKey) private var contentLanguage: ContentLanguage = .system

    var body: some View {
        let comingUp = model.events.map {
            NowComingUp(
                calendarEvents: $0, dashboardEvents: dashboardEvents, shownAbove: shownAbove, now: now)
        }
        let showsRecent = comingUp?.recent.isEmpty == false

        if NowComingUp.needsColumn(comingUp, notice: model.notice) {
            Section {
                if let notice = model.notice {
                    NowComingUpNoticeRow(notice: notice) {
                        Task { await model.reload() }
                    }
                }
                if let comingUp {
                    if comingUp.days.isEmpty {
                        // With only a notice to show, everything coming up is
                        // in the spotlight or On Sale: nothing to call empty.
                        if comingUp.isAllShownAbove == false {
                            NowComingUpEmpty(feedURL: feedURL)
                        }
                    } else {
                        ForEach(comingUp.days) { day in
                            NowComingUpDayHeader(date: day.date, today: comingUp.today)
                                .listRowSeparator(.hidden)
                            ForEach(day.entries) { entry in
                                ticket(entry)
                            }
                        }
                    }
                } else if model.notice == nil {
                    NowComingUpLoading()
                }
                if showsRecent == false {
                    fullScheduleRow
                }
            } header: {
                Text(.Now.comingUpHeader)
            }
        }

        if let comingUp, showsRecent {
            Section {
                ForEach(comingUp.recent) { entry in
                    ticket(entry)
                }
                fullScheduleRow
            } header: {
                Text(.Now.recentlyHeader)
            }
        }
    }

    /// One entry; tapping it opens its details.
    private func ticket(_ entry: NowEntry) -> some View {
        Button {
            open(entry.event)
        } label: {
            EventTicketRow(
                event: entry.event, entry: entry.calendarEntry, contentLanguage: contentLanguage, now: now
            )
            .contentShape(.rect)
        }
        .tint(.primary)
        .listRowButtonStyle()
        // From the stub's edge, not from the time inside it.
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
    }

    private var fullScheduleRow: some View {
        Button {
            router.selectedTab = .schedule
            router.scheduleFocus = .date(JapanDate.today(at: now))
        } label: {
            HStack {
                Text(.Now.seeFullSchedule)
                    .foregroundStyle(.tint)
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .listRowButtonStyle()
    }
}
