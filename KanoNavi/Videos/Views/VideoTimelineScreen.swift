import KanoNaviCore
import SwiftUI

/// The video timeline: a feed of every dated video newest first by Japan
/// month (in a wide window, a grid that spans it), paged as it scrolls,
/// narrowed by the filter menus and started at a month chosen in the month
/// picker. The navigation subtitle names the section
/// at the top, On Air or a month, abbreviated at accessibility text sizes. A
/// failed read keeps the videos on screen and says so.
struct VideoTimelineScreen: View {
    /// Built when the body first reads it; see ``model``.
    @State private var lazyModel: LazyValue<VideoTimelineModel>
    /// The `id` of the first section with a video on screen, once one is.
    @State private var topSectionID: String?
    /// The video at the top, which stays in place when the pages are read
    /// again and videos are added or removed above it; empty while the list
    /// is at its top.
    @State private var position = ScrollPosition(idType: TimelineSlot.self)
    /// The dashboard's revision, which changes when the service's data does.
    let revision: Int?

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.screenLayout) private var layout

    init(client: APIClient, revision: Int?) {
        // Reads the cached newest page at once, so the timeline is on the
        // first frame, but only for the model that is kept: this runs each
        // time `VideosView` is drawn.
        _lazyModel = State(
            initialValue: LazyValue {
                VideoTimelineModel(
                    months: VideoTimelineSource.months(client: client),
                    page: VideoTimelineSource.page(client: client),
                    cachedFirstPage: VideoTimelineSource.cachedFirstPage(client: client))
            })
        self.revision = revision
    }

    private var model: VideoTimelineModel { lazyModel.value }

    var body: some View {
        @Bindable var model = model
        let metrics = VideoTimelineMetrics.forLayout(layout)
        ScrollView {
            VideoTimelineStack(metrics: metrics) {
                if let notice = model.notice {
                    Section {
                    } header: {
                        VideoTimelineStatusNotice(notice: notice, retry: retry)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, metrics.itemInset)
                            .padding(.vertical)
                    }
                }

                VideoTimelineItems(model: model, metrics: metrics)
            }
        }
        .scrollPosition($position, anchor: .top)
        // A scroll to the top, such as a tap on the tab, does not update the
        // position, which would then pull the list back to the video it
        // held. At the top there is nothing to hold: new videos show above.
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y <= -geometry.contentInsets.top + 1
        } action: { _, isAtTop in
            if isAtTop, position.viewID != nil {
                position = ScrollPosition(idType: TimelineSlot.self)
            }
        }
        // The feed keeps a readable column; the grid spans the window.
        .readableContentWidth(isEnabled: metrics.isGrid == false)
        // Reports only when a video comes on or goes off screen, and sets
        // the state only when the top section changes. The feed runs under
        // the navigation bar, so a video counts while 30% of it shows: about
        // until it slides under the bar.
        .onScrollTargetVisibilityChange(idType: TimelineSlot.self, threshold: 0.3) { slots in
            guard let id = VideoTimelineSection.topID(of: model.sections, visible: slots),
                id != topSectionID
            else { return }
            topSectionID = id
        }
        // Each start is its own feed, shown from its top, even when its
        // pages were read before.
        .id(model.start)
        .decodesFirstScreenImagesAtOnce()
        .refreshableScreen(action: model.refresh)
        .navigationTitle(.tabVideos)
        .navigationSubtitle(subtitle ?? Text(verbatim: ""))
        .toolbar {
            ToolbarItemGroup(placement: .barLeading) {
                VideoKindMenu(selection: $model.filter.kind)
                VideoPlatformMenu(selection: $model.filter.platform)
            }
            if let index = model.index, index.months.isEmpty == false {
                ToolbarItem(placement: .primaryAction) {
                    MonthPickerButton(index: index, selection: $model.start, unit: .videos)
                        .accessibilityIdentifier("videos.month")
                }
            }
        }
        .onChange(of: model.start) {
            // A new feed is shown from its top.
            topSectionID = nil
            position = ScrollPosition(idType: TimelineSlot.self)
        }
        // The pages already read are read again when the service's data
        // changes, keeping them on screen until the reads return.
        .onChange(of: revision) { old, new in
            guard old != nil else { return }
            Task { await model.reloadAfterChange(revision: new) }
        }
        // A read that failed, or fell back to the copy saved on this device,
        // is read again once the app reaches the service.
        .onServiceReached(perform: model.reloadAfterReconnect)
        .task(id: model.start) {
            await model.loadIfNeeded()
        }
        .task(id: model.filter) {
            await model.fill()
        }
    }

    /// The name of the section at the top, or of the first section until a
    /// video is on screen.
    private var subtitle: Text? {
        guard model.listing != nil else { return nil }
        let sections = model.sections
        let top = sections.first { $0.id == topSectionID } ?? sections.first
        return top?.title(locale: locale, abbreviated: dynamicTypeSize.isAccessibilitySize)
    }

    private func retry() {
        Task { await model.refresh() }
    }
}
