import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The Schedule tab in the wide layout of a Mac window or a regular-width
/// iPad, as in Calendar there: the month's name over the Month or List mode
/// (see ``ScheduleWideMonthScroll`` and ``ScheduleWideListContent``), with a
/// segmented Month and List control and the calendar subscription menu in the
/// toolbar. ‹ Today › stands at the trailing end of a Mac's toolbar, or of the
/// month's name on iPad (see ``MonthStepsPlacement``). Month uses the full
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
            ScheduleWideHeading(model: model, retry: retry, go: go)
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
            if MonthStepsPlacement.platform == .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    ScheduleMonthSteps.buttons(go: go)
                }
            }
        }
    }

    private func retry() {
        Task { await model.refresh() }
    }
}
