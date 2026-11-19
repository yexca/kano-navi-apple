import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The Schedule tab in the wide layout of a Mac window or a regular-width
/// iPad, as in Calendar there: the month's name over the Month or List mode
/// (see ``ScheduleWideMonthPages`` and ``ScheduleWideListContent``), with a
/// segmented Month and List control in the middle of the toolbar and the
/// calendar subscription menu and ‹ Today › at its trailing end.
struct ScheduleWideContent: View {
    let model: ScheduleModel
    @Binding var mode: ScheduleWideMode
    let feedURL: URL
    let contentLanguage: ContentLanguage
    let go: (ScheduleMonthStep) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            ScheduleMonthHeader(month: model.displayedMonth)
            if let notice = model.notice {
                ScheduleStatusNotice(notice: notice, retry: retry)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ZStack {
                switch mode {
                case .month:
                    ScheduleWideMonthPages(model: model, contentLanguage: contentLanguage, select: select)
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

    /// Selects a clicked day. At accessibility text sizes, where the month
    /// shows its entries as dots, the day opens in List instead.
    private func select(_ date: JapanDate) {
        model.select(date)
        if dynamicTypeSize.isAccessibilitySize {
            mode = .list
        }
    }

    private func retry() {
        Task { await model.refresh() }
    }
}
