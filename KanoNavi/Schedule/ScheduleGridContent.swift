import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The phone layout's grid: months scrolling vertically one after another
/// under the pinned month name and weekday row, as in iPhone Calendar. The
/// month at the top is the model's month, which names the header and is
/// read with the months beside it as it comes into view.
///
/// A vertical pinch stretches the week rows with the fingers, keeping the
/// week under the pinch's centre in place, and on release they settle on the
/// nearest level (see ``ScheduleGridZoom``). A level chosen from the mode
/// menu, or by VoiceOver's zoom actions, settles the same way around the
/// week at the top. Only the rows' height changes on the way; days redraw
/// only where what they draw changes, and no month is indexed again.
struct ScheduleGridContent: View {
    let model: ScheduleModel
    let zoom: ScheduleGridZoom
    let contentLanguage: ContentLanguage
    /// Counts Today taps; each one scrolls to today's month.
    let todayTaps: Int
    /// Counts requests to bring the model's month to the top, made before
    /// the List mode takes its place.
    var alignRequests = 0
    /// Called once the model's month is at the top after a request.
    var onAligned: () -> Void = {}
    /// The latest request to settle on a level chosen from the menu.
    var zoomRequest: ScheduleZoomRequest?
    /// Called with the level a pinch or a VoiceOver action settles on.
    var onZoomed: (ScheduleGridLevel) -> Void = { _ in }
    let openDay: (JapanDate) -> Void

    /// The month the scroll view opens on, set as it appears rather than in
    /// the initializer, which runs on every update of the screen above, so
    /// that screen never depends on the month.
    @State private var position = ScrollPosition(idType: JapanDate.self)
    /// The month scrolling last brought to the top, so that showing it does
    /// not scroll again.
    @State private var scrolledMonth: JapanDate?
    /// Whether the scroll view has landed on the month it opened on. Until
    /// then, the months it passes do not count as the month in view.
    @State private var hasLanded = false
    /// The month a landing keeps at the top, until the grid has settled or
    /// something else moves it.
    @State private var landingMonth: JapanDate?
    /// The week a resize keeps in place, while the rows resize.
    @State private var anchor: ScheduleZoomAnchor?
    /// The rows' height on screen over the zoom's, measured when a resize
    /// begins, since text sizes scale the rows.
    @State private var rowScale: CGFloat = 1
    /// The month last found in view, named once a resize settles.
    @State private var monthInView: JapanDate?
    /// The latest level a VoiceOver action stepped to.
    @State private var stepRequest: ScheduleZoomRequest?
    @State private var geometry: ScheduleGridGeometry
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    init(
        model: ScheduleModel, zoom: ScheduleGridZoom, contentLanguage: ContentLanguage, todayTaps: Int,
        alignRequests: Int = 0, onAligned: @escaping () -> Void = {}, zoomRequest: ScheduleZoomRequest? = nil,
        onZoomed: @escaping (ScheduleGridLevel) -> Void = { _ in },
        geometry: ScheduleGridGeometry = ScheduleGridGeometry(), openDay: @escaping (JapanDate) -> Void
    ) {
        self.model = model
        self.zoom = zoom
        self.contentLanguage = contentLanguage
        self.todayTaps = todayTaps
        self.alignRequests = alignRequests
        self.onAligned = onAligned
        self.zoomRequest = zoomRequest
        self.onZoomed = onZoomed
        _geometry = State(initialValue: geometry)
        self.openDay = openDay
    }

    var body: some View {
        ScrollViewReader { proxy in
            months
                .scrollPosition($position, anchor: .top)
                .scrollDisabled(zoom.isPinching)
                // The scroll view's own frame, below the pinned header and
                // above the tab bar, which a scroll to a week lines its
                // anchor up with.
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
                    geometry.viewportHeight = height
                }
                // Above the days' buttons, so a pinch never opens a day.
                .highPriorityGesture(pinch(with: proxy))
                .task {
                    await land(on: model.displayedMonth, with: proxy)
                }
                .onScrollPhaseChange { _, phase in
                    if phase == .tracking || phase == .interacting {
                        endLanding()
                    }
                }
                .onAppear {
                    position = ScrollPosition(id: model.displayedMonth, anchor: .top)
                    geometry.onMonthInView = { month in
                        monthInView = month
                        // While the rows resize, the months moving past are
                        // not the month in view; it is named once they
                        // settle.
                        guard anchor == nil, zoom.isPinching == false else { return }
                        name(month)
                    }
                }
                .onDisappear {
                    // The closure holds this view, whose state holds the
                    // geometry; letting it go ends that cycle.
                    geometry.onMonthInView = { _ in }
                }
                .onChange(of: zoomRequest) { _, request in
                    guard let request else { return }
                    settle(on: request.level, around: topAnchor(), with: proxy)
                }
                .onChange(of: stepRequest) { _, request in
                    guard let request else { return }
                    settle(on: request.level, around: topAnchor(), with: proxy)
                    onZoomed(request.level)
                }
                .onChange(of: alignRequests) {
                    endLanding()
                    scrolledMonth = model.displayedMonth
                    withAnimation(ScheduleModeSwitch.alignAnimation, completionCriteria: .logicallyComplete) {
                        proxy.scrollTo(model.displayedMonth, anchor: .top)
                    } completion: {
                        onAligned()
                    }
                }
                .onChange(of: todayTaps) {
                    endLanding()
                    withAnimation {
                        proxy.scrollTo(model.today.firstOfMonth, anchor: .top)
                    }
                }
                .modifier(
                    ScheduleGridMonthFollower(model: model, scrolledMonth: scrolledMonth) { month in
                        endLanding()
                        withAnimation {
                            proxy.scrollTo(month, anchor: .top)
                        }
                    })
        }
        // Applied before the pinned row, so the row's content does not pick
        // up its own refresh control.
        .refreshableScreen {
            await model.refresh()
        }
        // The pinned header is opaque; the edge effect would draw the
        // scrolled months over it.
        .scrollEdgeEffectHidden(true, for: .top)
        .safeAreaBar(edge: .top) {
            VStack(spacing: 0) {
                ScheduleGridHeading(model: model)
                ScheduleWeekdayRow()
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .padding(.vertical, 6)
                ScheduleHairline()
            }
            .background(.background)
        }
    }

    private var months: some View {
        let today = model.today
        return ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(model.browsableMonths, id: \.self) { month in
                    ScheduleMonthView(
                        month: month, today: today, days: model.monthDays[month],
                        notice: model.notice(for: month), zoom: zoom, showsLabel: true, selectedDate: nil,
                        contentLanguage: contentLanguage, action: openDay, page: nil, zoomBy: stepLevel(by:),
                        retry: { retry(month) },
                        weeksFrame: { frame in geometry.setWeeks(of: month, frame: frame) }
                    )
                    .equatable()
                    .id(month)
                    .onGeometryChange(for: Bool.self) { proxy in
                        abs(proxy.frame(in: .scrollView).minY) < 1
                    } action: { isAtTop in
                        geometry.setMonth(month, isAtTop: isAtTop)
                    }
                    .onDisappear {
                        geometry.removeMonth(month)
                    }
                }
            }
            .scrollTargetLayout()
        }
    }

    // MARK: Zoom

    /// A vertical pinch that stretches the rows with the fingers and lets
    /// them settle on a level when it ends.
    private func pinch(with proxy: ScrollViewProxy) -> some Gesture {
        MagnifyGesture(minimumScaleDelta: 0.02)
            .onChanged { value in
                if zoom.isPinching == false {
                    beginPinch(at: value.startLocation.y)
                }
                zoom.stretch(by: value.magnification)
                keepAnchor(with: proxy)
            }
            .onEnded { value in
                guard zoom.isPinching else { return }
                let level = zoom.settlingLevel(scaleVelocity: value.velocity)
                settle(on: level, around: anchor, with: proxy)
                onZoomed(level)
            }
    }

    private func beginPinch(at location: CGFloat) {
        endLanding()
        measureRowScale()
        anchor = ScheduleZoomAnchor.find(at: location, in: geometry.visibleWeeks())
        zoom.beginPinch()
    }

    /// Keeps the anchored week where it was as the rows stretch.
    private func keepAnchor(with proxy: ScrollViewProxy) {
        guard let anchor else { return }
        proxy.scrollTo(
            anchor.week,
            anchor: anchor.unitPoint(
                rowHeight: zoom.rowHeight * rowScale, viewportHeight: geometry.viewportHeight))
    }

    /// The week at the top of the visible region, kept in place when a level
    /// is chosen from the menu or by VoiceOver.
    private func topAnchor() -> ScheduleZoomAnchor? {
        measureRowScale()
        return ScheduleZoomAnchor.find(at: 0, in: geometry.visibleWeeks())
    }

    private func measureRowScale() {
        if let week = geometry.visibleWeeks().first, zoom.rowHeight > 0 {
            rowScale = week.height / zoom.rowHeight
        }
    }

    /// Steps the level for VoiceOver, around the week at the top.
    private func stepLevel(by step: Int) {
        guard let level = ScheduleGridLevel(rawValue: zoom.level.rawValue + step) else { return }
        stepRequest = stepRequest?.next(level) ?? ScheduleZoomRequest(level: level, serial: 0)
    }

    /// Settles the rows on `level` with a spring, keeping `anchor`'s week
    /// in place; at once under Reduce Motion.
    private func settle(
        on level: ScheduleGridLevel, around anchor: ScheduleZoomAnchor?, with proxy: ScrollViewProxy
    ) {
        endLanding()
        self.anchor = anchor
        let animation: Animation? = reducesMotion ? nil : Self.settleAnimation
        withAnimation(animation, completionCriteria: .logicallyComplete) {
            zoom.rest(on: level)
            keepAnchor(with: proxy)
        } completion: {
            // Months coming into view above the week as the rows shrink are
            // measured only once they appear, which can move it; it goes
            // back to its place before the anchor is let go.
            var exact = Transaction()
            exact.disablesAnimations = true
            withTransaction(exact) {
                keepAnchor(with: proxy)
            }
            self.anchor = nil
            name(monthInView)
        }
    }

    /// The rows settling on a level.
    static let settleAnimation = Animation.spring(duration: 0.35, bounce: 0.1)

    // MARK: Months

    /// Names the month in view as the model's month, once the grid has
    /// landed: until then, the months the lazy stack passes on the way are
    /// not the month in view.
    private func name(_ month: JapanDate?) {
        guard hasLanded, let month, month != scrolledMonth else { return }
        scrolledMonth = month
        model.showMonth(month)
    }

    private func retry(_ month: JapanDate) {
        Task { await model.load(month) }
    }

    /// Brings a month to the top as the grid appears and keeps it there
    /// while the grid settles.
    ///
    /// The lazy stack places a month it has not drawn by the heights of the
    /// ones it has, so it can move the grid once more after a scroll: the
    /// month after one of six weeks, as December 2026 is, ends up a week
    /// lower, under the last week of the month before.
    private func land(on month: JapanDate, with proxy: ScrollViewProxy) async {
        hasLanded = false
        landingMonth = month
        let end = ContinuousClock.now + Self.landingTime
        repeat {
            if geometry.monthAtTop != month {
                proxy.scrollTo(month, anchor: .top)
            }
            try? await Task.sleep(for: .milliseconds(16))
            guard Task.isCancelled == false, landingMonth == month else { return }
        } while ContinuousClock.now < end
        endLanding()
    }

    /// Leaves the grid where it is from now on, naming the months it shows.
    private func endLanding() {
        guard let month = landingMonth else { return }
        landingMonth = nil
        scrolledMonth = month
        hasLanded = true
    }

    /// How long the lazy stack may move the grid by itself after it appears.
    static let landingTime = Duration.seconds(1)
}
