import KanoNaviCore
import SwiftUI

/// The post timeline: every post, reply or repost newest first, as the kind
/// menu chooses, each post, own thread or run of reposts in its own card, by
/// Japan month, paged as it scrolls, narrowed by the account menu and started
/// at a month chosen in the month picker. The navigation subtitle names the
/// month at the top, abbreviated at accessibility text sizes. A failed read
/// keeps the posts on screen and says so.
///
/// In the wide layout the kind, account and month controls sit in an
/// inspector beside the timeline, shown at first and toggled from the
/// toolbar; while it is hidden they are back in the toolbar.
struct PostTimelineScreen: View {
    /// Built when the body first reads it; see ``model``.
    @State private var lazyModel: LazyValue<PostTimelineModel>
    /// The `id` of the first section with a post on screen, once one is.
    @State private var topSectionID: String?
    /// The post at the top, which stays in place when the pages are read
    /// again and posts are added or removed above it; empty while the list
    /// is at its top.
    @State private var position = ScrollPosition(idType: TimelineSlot.self)
    /// The images the viewer pages through, a post's or a quote's.
    @State private var gallery: PostGallery?
    /// The image the viewer opens on; `nil` while it is closed.
    @State private var openedImage: PostImage?
    /// Whether the wide layout shows the controls in the inspector.
    @SceneStorage("posts.showsInspector") private var showsInspector = true
    /// The dashboard's revision, which changes when the service's data does.
    let revision: Int?
    let avatarFallback: PostAvatarFallback

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.screenLayout) private var layout

    init(client: APIClient, revision: Int?, avatarFallback: PostAvatarFallback) {
        // Reads the cached newest page at once, so the timeline is on the
        // first frame, but only for the model that is kept: this runs each
        // time `PostsView` is drawn.
        _lazyModel = State(
            initialValue: LazyValue {
                let model = PostTimelineModel(
                    months: PostTimelineSource.months(client: client),
                    page: PostTimelineSource.page(client: client),
                    cachedFirstPage: PostTimelineSource.cachedFirstPage(client: client))
                model.avatarFallback = avatarFallback
                return model
            })
        self.revision = revision
        self.avatarFallback = avatarFallback
    }

    private var model: PostTimelineModel { lazyModel.value }

    var body: some View {
        @Bindable var model = model
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let notice = model.notice {
                    PostTimelineStatusNotice(notice: notice, retry: retry)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }

                PostTimelineItems(model: model, openImage: openImage(in:at:))
            }
            .scrollTargetLayout()
        }
        .scrollPosition($position, anchor: .top)
        // A scroll to the top, such as a tap on the tab, does not update the
        // position, which would then pull the list back to the post it
        // held. At the top there is nothing to hold: new posts show above.
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y <= -geometry.contentInsets.top + 1
        } action: { _, isAtTop in
            if isAtTop, position.viewID != nil {
                position = ScrollPosition(idType: TimelineSlot.self)
            }
        }
        .readableContentWidth()
        .background(Color.groupedBackground)
        // Reports only when a post comes on or goes off screen, and sets the
        // state only when the top section changes. The posts run under the
        // navigation bar, so a post counts while 30% of it shows.
        .onScrollTargetVisibilityChange(idType: TimelineSlot.self, threshold: 0.3) { slots in
            guard let id = PostTimelineSection.topID(of: model.sections, visible: slots), id != topSectionID
            else { return }
            topSectionID = id
        }
        // Each kind, start and account is its own timeline, shown from its top,
        // even when its pages were read before.
        .id(model.key)
        .decodesFirstScreenImagesAtOnce()
        .refreshableScreen(action: model.refresh)
        .wideInspector(isPresented: $showsInspector) {
            PostTimelineInspector(
                kind: $model.kind, account: $model.account, start: $model.start,
                accountOptions: filterOptions,
                index: model.index
            )
            .inspectorColumnWidth(min: 240, ideal: 270, max: 340)
        }
        // The viewer belongs to the screen rather than to a card, which the
        // lazy stack may release while it is open, or to the list, which is
        // made again when the window gains or loses the inspector.
        .mediaViewer(item: $openedImage, in: gallery?.images ?? [], video: \.video) { image in
            image.source
        } label: { image in
            PostImageTile.label(of: image)
        } caption: { [gallery] image in
            if let gallery {
                PostImageCaption(image: image, gallery: gallery)
            }
        }
        .navigationTitle(.tabPosts)
        .navigationSubtitle(subtitle ?? Text(verbatim: ""))
        .toolbar {
            if controlsInToolbar {
                ToolbarItemGroup(placement: .barLeading) {
                    PostKindMenu(selection: $model.kind)
                    ArchiveFilterMenu(
                        options: filterOptions, selection: $model.account, title: .Posts.accountFilter
                    )
                    .accessibilityIdentifier("posts.filter")
                }
                if let index = model.index, index.months.isEmpty == false {
                    ToolbarItem(placement: .primaryAction) {
                        MonthPickerButton(index: index, selection: $model.start, unit: .posts)
                            .accessibilityIdentifier("posts.month")
                    }
                }
            }
            if layout == .wide {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: toggleInspector) {
                        Label {
                            Text(showsInspector ? .Posts.hideFilters : .Posts.showFilters)
                        } icon: {
                            Image(systemName: "sidebar.trailing")
                        }
                    }
                    .help(Text(showsInspector ? .Posts.hideFilters : .Posts.showFilters))
                    .accessibilityIdentifier("posts.inspector")
                }
            }
        }
        .onChange(of: model.key) {
            // A new timeline is shown from its top.
            topSectionID = nil
            position = ScrollPosition(idType: TimelineSlot.self)
        }
        .onChange(of: avatarFallback) {
            model.avatarFallback = avatarFallback
        }
        .onChange(of: accounts) {
            // An account the board no longer follows shows every post again.
            if let account = model.account, accounts.contains(where: { $0.code == account }) == false {
                model.account = nil
            }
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
        .task(id: model.key) {
            await model.loadIfNeeded()
        }
    }

    /// Whether the toolbar holds the kind and account menus and the month
    /// picker: always in the compact layout, and in the wide one while the
    /// inspector is hidden.
    private var controlsInToolbar: Bool {
        layout == .compact || showsInspector == false
    }

    /// The accounts the filter offers.
    private var accounts: [PostFilterAccount] {
        PostAccountFilter.accounts(model.accountIndex?.postAccounts)
    }

    private var filterOptions: [ArchiveFilterOption] {
        PostAccountFilter.options(accounts: accounts, counts: model.counts, allCount: model.allCount)
    }

    /// The month at the top, or of the first post until one is on screen.
    private var subtitle: Text? {
        guard model.listing != nil else { return nil }
        let sections = model.sections
        guard let top = sections.first(where: { $0.id == topSectionID }) ?? sections.first else { return nil }
        let title = top.month.first.monthTitle(
            locale: locale, abbreviated: dynamicTypeSize.isAccessibilitySize)
        return Text(verbatim: title)
    }

    private func openImage(in gallery: PostGallery, at image: PostImage) {
        self.gallery = gallery
        openedImage = image
    }

    private func toggleInspector() {
        showsInspector.toggle()
    }

    private func retry() {
        Task { await model.refresh() }
    }
}
