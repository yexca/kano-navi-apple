import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The Schedule tab in the wide layout of a Mac window or a regular-width
/// iPad, as in Calendar there: the month's name over the Month or List mode
/// (see ``ScheduleWideMonthScroll`` and ``ScheduleWideListContent``), with a
/// segmented Month and List control in the toolbar, the calendar
/// subscription menu and ‹ Today › at its trailing end, and in Month an
/// inspector listing the selected day's entries (see
/// ``ScheduleWideDayInspector``), shown or hidden from the toolbar and kept
/// under ``AppSettings/scheduleInspectorKey``.
struct ScheduleWideContent: View {
    let model: ScheduleModel
    @Binding var mode: ScheduleWideMode
    let feedURL: URL
    let contentLanguage: ContentLanguage
    /// The latest request for the Month mode to bring a day's week to the
    /// top.
    let scrollRequest: ScheduleWideScrollRequest?
    let go: (ScheduleMonthStep) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(AppSettings.scheduleInspectorKey) private var showsInspector = true
    /// Whether the inspector is on screen: as chosen, in Month only.
    @State private var isInspectorPresented = false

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
                    ScheduleWideMonthScroll(
                        model: model, contentLanguage: contentLanguage, scrollRequest: scrollRequest,
                        select: select, page: { offset in go(offset < 0 ? .previous : .next) }
                    )
                    .transition(.opacity)
                case .list:
                    ScheduleWideListContent(model: model, contentLanguage: contentLanguage)
                        .transition(.opacity)
                }
            }
            .animation(ScheduleModeSwitch.crossFadeAnimation, value: mode)
        }
        .inspector(isPresented: $isInspectorPresented) {
            let date = model.selectedDate
            ScheduleWideDayInspector(
                date: date, today: model.today, entries: model.entries(on: date),
                isLoaded: model.monthDays[date.firstOfMonth] != nil, contentLanguage: contentLanguage
            )
            .inspectorColumnWidth(min: 240, ideal: 300, max: 420)
        }
        .onChange(of: InspectorState(isChosen: showsInspector, isMonth: mode == .month), initial: true) {
            _, state in
            isInspectorPresented = state.isChosen && state.isMonth
        }
        .onChange(of: isInspectorPresented) { _, isPresented in
            // Closed by the system, as when an iPad narrows it into a sheet.
            if mode == .month, isPresented != showsInspector {
                showsInspector = isPresented
            }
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
            if mode == .month {
                ToolbarItem(placement: .primaryAction) {
                    Button(.Schedule.inspector, systemImage: "sidebar.trailing") {
                        showsInspector.toggle()
                    }
                    .help(Text(.Schedule.inspector))
                }
            }
        }
    }

    private struct InspectorState: Equatable {
        let isChosen: Bool
        let isMonth: Bool
    }

    /// Selects a clicked day without moving the grid, which the inspector
    /// then lists. At accessibility text sizes, where the month shows its
    /// entries as dots, the inspector opens.
    private func select(_ date: JapanDate) {
        model.select(date, showsItsMonth: false)
        if dynamicTypeSize.isAccessibilitySize {
            showsInspector = true
        }
    }

    private func retry() {
        Task { await model.refresh() }
    }
}
