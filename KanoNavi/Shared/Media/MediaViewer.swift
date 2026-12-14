import SwiftUI

/// A full-screen viewer that pages through pictures.
///
/// Present it with `mediaViewer(item:in:video:source:label:caption:)`:
///
///     @State private var opened: JourneyPicture?
///
///     grid
///         .mediaViewer(item: $opened, in: pictures) { picture in
///             MediaImageSource(url: picture.url, width: picture.width, height: picture.height)
///         } label: { picture in
///             Text(picture.title)
///         } caption: { picture in
///             VStack(alignment: .leading) {
///                 Text(picture.title).font(.headline)
///                 Link(destination: picture.sourcePage) { Text(.Journey.source) }
///             }
///         }
///
/// - Swipe sideways to turn the page; pinch or double tap to zoom and drag
///   to move the picture while zoomed; drag down, tap Close or use the
///   VoiceOver escape gesture to close. A tap hides and shows the bars.
/// - On macOS the viewer is a lightbox over the whole window: a trackpad
///   swipe, the arrow keys, the buttons at the sides or the filmstrip turn
///   the page, a pinch or a double click zooms, and a click around the
///   picture, Esc or Close at the top right closes; a drag does not close
///   it. A wide window shows the caption in a column beside the picture
///   instead of over it.
/// - Each page loads the copy that fits the screen and shows a smaller copy
///   already in memory, such as the thumbnail, meanwhile. A missing file
///   says so; the caption stays, so keep the provenance link in it.
/// - A picture that `video` gives a video for is that video's still: its
///   page plays the video (see `MediaViewerVideoPage`) and does not zoom.
/// - The viewer is always dark, so `caption` is drawn in the dark
///   appearance: use semantic styles (`.primary`, `.secondary`) in it. A
///   caption taller than two fifths of the screen scrolls.
/// - `label` is what VoiceOver reads for the picture.
struct MediaViewer<Item: Identifiable, Caption: View>: View {
    private let items: [Item]
    private let video: (Item) -> MediaVideo?
    private let source: (Item) -> MediaImageSource
    private let label: (Item) -> Text
    private let caption: (Item) -> Caption

    @State private var currentID: Item.ID?
    @State private var showsBars = true
    @State private var isZoomed = false
    /// Whether the viewer is being pulled down to close.
    @State private var isPulled = false
    /// The width the pages were last scrolled to the current picture at;
    /// `nil` until the first time, while the pages stay hidden.
    @State private var placedWidth: CGFloat?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.mediaViewerClose) private var closeInHost
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    /// A viewer over `items` that opens on the item with the ID `start`.
    init(
        items: [Item], startingAt start: Item.ID, video: @escaping (Item) -> MediaVideo? = { _ in nil },
        source: @escaping (Item) -> MediaImageSource, label: @escaping (Item) -> Text,
        @ViewBuilder caption: @escaping (Item) -> Caption
    ) {
        self.items = items
        self.video = video
        self.source = source
        self.label = label
        self.caption = caption
        _currentID = State(initialValue: start)
    }

    var body: some View {
        let index = items.firstIndex { $0.id == currentID }
        // Read in the same layout pass that places the pages, so the first
        // frame already has its final layout: measured after layout, the
        // caption column arrived a frame late and shrank the picture.
        GeometryReader { proxy in
            let captionBeside = showsCaptionBeside(width: proxy.size.width)
            HStack(spacing: 0) {
                stage(index: index, height: proxy.size.height, captionBeside: captionBeside)
                if captionBeside, let index {
                    MediaViewerCaptionPanel {
                        caption(items[index])
                    }
                    .barOpacity(barsOpacity)
                }
            }
            .overlay(alignment: .top) {
                MediaViewerTopBar(
                    position: (index ?? 0) + 1, count: items.count,
                    closesAtTrailingEdge: MediaViewerPlatform.isLightbox, close: close
                )
                .barOpacity(barsOpacity)
            }
        }
        .background {
            if MediaViewerPlatform.isLightbox {
                Rectangle()
                    .fill(.black.opacity(0.84))
                    .background(.ultraThinMaterial)
                    .ignoresSafeArea()
            }
        }
        .environment(\.colorScheme, .dark)
        // A lightbox's buttons are pointed at, not tapped: larger targets.
        .controlSize(MediaViewerPlatform.isLightbox ? .large : .regular)
        .presentationBackground(.clear)
        .accessibilityAction(.escape, close)
        .mediaViewerArrowKeys(turn: turnPage)
    }

    /// The pages with the bars over them: in a lightbox the side buttons and
    /// the filmstrip, and the caption at the bottom unless it sits beside.
    /// Close and the counter span the whole viewer, so a lightbox's Close
    /// sits in the window's top right corner.
    private func stage(index: Int?, height: CGFloat, captionBeside: Bool) -> some View {
        pages
            .modifier(
                MediaViewerDismissGesture(
                    isEnabled: MediaViewerPlatform.isLightbox == false && isZoomed == false,
                    drawsBackdrop: MediaViewerPlatform.isLightbox == false, isActive: $isPulled, close: close)
            )
            .overlay {
                if MediaViewerPlatform.isLightbox, items.count > 1, let index {
                    MediaViewerPageButtons(
                        hasPrevious: index > 0, hasNext: index < items.count - 1, turn: turnPage
                    )
                    .barOpacity(barsOpacity)
                }
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) {
                    if MediaViewerPlatform.isLightbox, items.count > 1 {
                        MediaViewerFilmstrip(
                            items: items, currentID: currentID, source: source, label: label, select: show)
                    }
                    if captionBeside == false, let index {
                        MediaViewerCaptionBar(maxHeight: height * 0.4) {
                            caption(items[index])
                        }
                    }
                }
                .barOpacity(barsOpacity)
            }
    }

    private var pages: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(items) { item in
                        page(item)
                            .padding(pageInsets)
                            .contentShape(.rect)
                            .onTapGesture(perform: tapAround)
                            .containerRelativeFrame([.horizontal, .vertical])
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $currentID)
            .scrollIndicators(.hidden)
            .scrollDisabled(isZoomed || isPulled)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { width in
                place(at: width, with: proxy)
            }
            // Hidden until the first placing, so the pages never show the
            // first picture before the one the viewer opens on.
            .opacity(placedWidth == nil ? 0 : 1)
        }
        .ignoresSafeArea()
    }

    /// A lightbox keeps the picture clear of its bars: Close and the counter
    /// above, the side buttons, and the filmstrip below. A full-screen
    /// cover lets the picture fill the screen under bars that a tap hides.
    private var pageInsets: EdgeInsets {
        guard MediaViewerPlatform.isLightbox else { return EdgeInsets() }
        return EdgeInsets(top: 64, leading: 64, bottom: items.count > 1 ? 88 : 24, trailing: 64)
    }

    /// A lightbox wide enough to give the caption a column of its own beside
    /// a picture still wider than the column.
    private func showsCaptionBeside(width: CGFloat) -> Bool {
        MediaViewerPlatform.isLightbox && width >= 860
    }

    @ViewBuilder private func page(_ item: Item) -> some View {
        if let video = video(item) {
            MediaViewerVideoPage(
                video: video, still: source(item), label: label(item), isCurrent: item.id == currentID,
                showsControls: barsOpacity > 0, tap: toggleBars)
        } else {
            MediaViewerPage(
                source: source(item), label: label(item), isZoomed: $isZoomed, tap: toggleBars,
                tapAround: tapAround)
        }
    }

    /// The bars stay for VoiceOver, which cannot tap the picture to bring
    /// them back, and hide while the viewer is pulled down.
    private var barsOpacity: Double {
        (showsBars || isVoiceOverOn) && isPulled == false ? 1 : 0
    }

    /// Shows the picture `step` places away, unless the picture is zoomed,
    /// as a swipe does.
    private func turnPage(by step: Int) {
        guard let index = items.firstIndex(where: { $0.id == currentID }) else { return }
        let target = index + step
        guard items.indices.contains(target) else { return }
        show(items[target].id)
    }

    /// Turns to the picture with the ID `id`, unless the picture is zoomed.
    private func show(_ id: Item.ID) {
        guard isZoomed == false else { return }
        withAnimation(.snappy(duration: 0.3)) {
            currentID = id
        }
    }

    /// Scrolls the pages to the current picture for a new width. The pages
    /// keep their scroll offset in points when their width changes, as it
    /// does while the viewer is presented and when a Mac window is resized,
    /// which would leave another picture, or part of two, on screen.
    private func place(at width: CGFloat, with proxy: ScrollViewProxy) {
        guard width > 0, width != placedWidth, let currentID else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            proxy.scrollTo(currentID)
            placedWidth = width
        }
    }

    private func toggleBars() {
        showsBars.toggle()
    }

    /// A tap beside the picture: a lightbox closes, as a click on a dimmed
    /// window behind a picture does; a full-screen cover, which has nothing
    /// around its picture to click, shows or hides the bars.
    private func tapAround() {
        if MediaViewerPlatform.isLightbox {
            close()
        } else {
            toggleBars()
        }
    }

    private func close() {
        if let closeInHost {
            closeInHost()
        } else {
            dismiss()
        }
    }
}

extension View {
    /// Fades a bar of the viewer in and out. The animation covers the
    /// opacity alone, so it never takes over the pages' own motion, such as
    /// a pull springing back.
    fileprivate func barOpacity(_ opacity: Double) -> some View {
        animation(.easeInOut(duration: 0.2)) { $0.opacity(opacity) }
    }
}

#Preview {
    let items = (1...3).map { number in
        MediaViewerPreviewItem(
            id: number, url: URL(string: "https://example.com/media/journey/\(number).jpg")!)
    }
    MediaViewer(items: items, startingAt: 2) { item in
        MediaImageSource(url: item.url, width: 800, height: 1200)
    } label: { item in
        Text(verbatim: "Picture \(item.id)")
    } caption: { item in
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: "Picture \(item.id)")
                .font(.headline)
            Text(verbatim: "Credit line")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
    .environment(\.mediaImageLoader, MediaImageLoader { _ in throw MediaImageError.unavailable })
}
