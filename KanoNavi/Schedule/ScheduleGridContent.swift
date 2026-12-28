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
    /// that screen never depends on the month. Someone scrolling the grid
    /// leaves the month they reached in it. The scroll view goes back to it
    /// when its content changes height, so the grid lets go of it before it
    /// moves in any other way (see ``letGo()``).
    @State private var position = ScrollPosition(idType: JapanDate.self)
    /// The month scrolling last brought to the top, so that showing it does
    /// not scroll again.
    @State private var scrolledMonth: JapanDate?
    /// The month the grid opens on or scrolls to, kept at the top until the
    /// grid has settled or something else moves it.
    @State private var landingMonth: JapanDate?
    /// Counts the scrolls to a month; each one lands on it.
    @State private var landings = 0
    /// The week a resize keeps in place, while the rows resize.
    @State private var anchor: ScheduleZoomAnchor?
    /// Counts the resizes, so that only the last one's end is taken in.
    @State private var settles = 0
    /// Whether the rows are settling on a level.
    @State private var isSettling = false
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
                .task(id: landings) {
                    await land(on: model.displayedMonth, with: proxy)
                }
                .onScrollPhaseChange { _, phase in
                    geometry.isScrolling = phase == .animating
                    if phase == .tracking || phase == .interacting, landingMonth != nil {
                        endLanding()
                        name(monthInView)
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
                    letGo()
                    scrolledMonth = model.displayedMonth
                    withAnimation(ScheduleModeSwitch.alignAnimation, completionCriteria: .logicallyComplete) {
                        proxy.scrollTo(model.displayedMonth, anchor: .top)
                    } completion: {
                        onAligned()
                    }
                }
                .onChange(of: todayTaps) {
                    scroll(to: model.today.firstOfMonth, with: proxy)
                }
                .modifier(
                    ScheduleGridMonthFollower(model: model, scrolledMonth: scrolledMonth) { month in
                        scroll(to: month, with: proxy)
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
                    .onAppear {
                        geometry.showMonth(month)
                    }
                    .onDisappear {
                        geometry.hideMonth(month)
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
        letGo()
        settles += 1
        isSettling = false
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
    ///
    /// A grid on its way to a month goes on to it once the rows have settled:
    /// the menu's choice arrives only when the menu has closed, which can be
    /// after a tap on Today that followed it. It never does both at once, for
    /// SwiftUI then draws new months off the main thread and crashes.
    private func settle(
        on level: ScheduleGridLevel, around anchor: ScheduleZoomAnchor?, with proxy: ScrollViewProxy
    ) {
        let month = landingMonth
        letGo()
        if let month { head(for: month) }
        self.anchor = anchor
        isSettling = true
        settles += 1
        let settle = settles
        let animation: Animation? = reducesMotion ? nil : Self.settleAnimation
        withAnimation(animation, completionCriteria: .logicallyComplete) {
            zoom.rest(on: level)
            keepAnchor(with: proxy)
        } completion: {
            endSettle(settle, with: proxy)
        }
        // SwiftUI can stop the animation halfway without ever ending it.
        Task {
            try? await Task.sleep(for: Self.longestSettle)
            endSettle(settle, with: proxy)
        }
    }

    /// Ends the resize counted as `settle`, unless it has ended or another
    /// has begun.
    private func endSettle(_ settle: Int, with proxy: ScrollViewProxy) {
        guard isSettling, settle == settles else { return }
        isSettling = false
        if let month = landingMonth {
            anchor = nil
            scroll(to: month, with: proxy)
            return
        }
        // Months coming into view above the week as the rows shrink are
        // measured only once they appear, which can move it; it goes back to
        // its place before the anchor is let go.
        var exact = Transaction()
        exact.disablesAnimations = true
        withTransaction(exact) {
            keepAnchor(with: proxy)
        }
        anchor = nil
        name(monthInView)
    }

    /// The rows settling on a level.
    static let settleAnimation = Animation.spring(duration: 0.35, bounce: 0.1)
    /// The time after which the rows count as settled without word from
    /// SwiftUI, well over the animation's.
    static let longestSettle = Duration.milliseconds(800)

    // MARK: Months

    /// Names the month in view as the model's month, once the grid has
    /// landed: until then, the months the lazy stack passes on the way are
    /// not the month in view.
    private func name(_ month: JapanDate?) {
        guard geometry.hasLanded, let month, month != scrolledMonth else { return }
        scrolledMonth = month
        model.showMonth(month)
    }

    private func retry(_ month: JapanDate) {
        Task { await model.load(month) }
    }

    /// Scrolls to the model's month, for Today or when it changes from
    /// outside the grid, and lands on it; while the rows settle on a level,
    /// once they have. The months passed on the way are not named.
    private func scroll(to month: JapanDate, with proxy: ScrollViewProxy) {
        letGo()
        head(for: month)
        guard isSettling == false else { return }
        withAnimation {
            proxy.scrollTo(month, anchor: .top)
        }
        landings += 1
    }

    /// Keeps a month at the top while the grid settles, as it appears and
    /// after a scroll to the month (see ``ScheduleGridLanding``).
    private func land(on month: JapanDate, with proxy: ScrollViewProxy) async {
        head(for: month)
        var landing = ScheduleGridLanding(month: month, followsScroll: landings > 0)
        while true {
            switch landing.look(
                monthAtTop: geometry.monthAtTop, isScrolling: geometry.isScrolling || isSettling)
            {
            case .scroll: proxy.scrollTo(month, anchor: .top)
            case .wait: break
            case .end: return endLanding()
            }
            try? await Task.sleep(for: ScheduleGridLanding.interval)
            guard Task.isCancelled == false, landingMonth == month else { return }
        }
    }

    /// Has the grid on its way to a month from now on.
    private func head(for month: JapanDate) {
        landingMonth = month
        geometry.hasLanded = false
    }

    /// Lets go of the month the grid keeps in place, before something else
    /// moves it.
    private func letGo() {
        position = ScrollPosition(idType: JapanDate.self)
        endLanding()
    }

    /// Leaves the grid where it is from now on, naming the months it shows.
    private func endLanding() {
        guard let month = landingMonth else { return }
        landingMonth = nil
        scrolledMonth = month
        geometry.hasLanded = true
    }
}
