import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The Schedule tab in the wide layout of a Mac window or a regular-width
/// iPad, as in Calendar there: the month's name over the Month or List mode
/// (see ``ScheduleWideMonthScroll`` and ``ScheduleWideListContent``), with a
/// segmented Month and List control in the toolbar, and the calendar
/// subscription menu and ‹ Today › at its trailing end. Month uses the full
/// width; a day's entries open in popovers anchored to them.
struct ScheduleWideContent: View {
    let model: ScheduleModel
    @Binding var mode: ScheduleWideMode
    let feedURL: URL
    let contentLanguage: ContentLanguage
    /// The latest request for the Month mode to bring a day's week to the
    /// top.
    let scrollRequest: ScheduleWideScrollRequest?
    let go: (ScheduleMonthStep) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScheduleWideHeading(model: model, retry: retry)
            ZStack {
                switch mode {
                case .month:
                    ScheduleWideMonthScroll(
                        model: model, contentLanguage: contentLanguage, scrollRequest: scrollRequest,
                        page: { offset in go(offset < 0 ? .previous : .next) }
                    )
                    .transition(.opacity)
                case .list:
                    ScheduleWideListContent(model: model, contentLanguage: contentLanguage)
                        .transition(.opacity)
                }
            }
            .animation(ScheduleModeSwitch.crossFadeAnimation, value: mode)
        }
        .toolbar {
            ToolbarItem(placement: .barViewSwitcher) {
                Picker(.Schedule.modeMenu, selection: $mode) {
                    ForEach(ScheduleWideMode.allCases) { mode in
                        Text(mode.title)
                            .tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            ToolbarItem(placement: .primaryAction) {
                ScheduleSubscriptionMenu(feedURL: feedURL)
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button(.Schedule.previousMonth, systemImage: "chevron.left") {
                    go(.previous)
                }
                .help(Text(.Schedule.previousMonth))
                Button(.Schedule.today) {
                    go(.today)
                }
                .help(Text(.Schedule.goToToday))
                Button(.Schedule.nextMonth, systemImage: "chevron.right") {
                    go(.next)
                }
                .help(Text(.Schedule.nextMonth))
            }
        }
    }

    private func retry() {
        Task { await model.refresh() }
    }
}
