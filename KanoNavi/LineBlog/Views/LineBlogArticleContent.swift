import KanoNaviCore
import SwiftUI

/// The article laid out for reading: its title and date, its blocks, then
/// the comments, the neighbouring articles and where it was recovered
/// from. On a phone held upright, a picture the article opens with fills the
/// width above the title. Pictures open in the image viewer, which pages
/// through all of the article's pictures.
struct LineBlogArticleContent: View {
    let response: LineBlogPostResponse
    let layout: LineBlogArticleLayout
    let display: LineBlogTranslationDisplay
    /// The reading mode, or `nil` for an article without a translation.
    let mode: Binding<LineBlogReadingMode>?
    /// The article's comments, or `nil` while they have not been read.
    let comments: [LineBlogComment]?
    /// The archive's article list, for the comment count and the
    /// neighbours' titles and pictures; empty when it has not been read.
    let summaries: [LineBlogPostSummary]
    let notice: DocumentNotice?
    let reload: () async -> Void
    let show: (String) -> Void

    @State private var pictographs = LineBlogPictographStore()
    @State private var openedPicture: LineBlogPicture?
    @State private var place = LineBlogReadingPlace()
    /// The gap between paragraphs, wide enough at every text size to tell it
    /// from the gap between lines.
    @ScaledMetric(relativeTo: .body) private var blockSpacing: CGFloat = 20
    @Environment(\.mediaImageLoader) private var loader
    @Environment(\.displayScale) private var displayScale
    @Environment(\.screenLayout) private var screenLayout
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        let lead = fillsWidth ? layout.leadPicture : nil
        ScrollViewReader { proxy in
            ScrollView {
                // Not a lazy stack: an article is a few dozen blocks of very
                // different heights (a line of text, a tall photo), which a
                // lazy stack has to estimate and could fail to settle on.
                // Laid out whole, every block has its real height from the
                // start; pictures still load only once they scroll into view.
                VStack(alignment: .leading, spacing: 0) {
                    if let lead {
                        LineBlogFigurePicture(picture: lead, isThumbnail: false, cornerRadius: 0, open: open)
                    }

                    VStack(alignment: .leading, spacing: blockSpacing) {
                        if let notice {
                            DocumentStatusNotice(notice: notice, reload: reload)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.fill.quaternary, in: .rect(cornerRadius: 12))
                        }

                        LineBlogArticleHeader(
                            title: LineBlogTitle(response.post.title, display: display),
                            published: response.post.published, mode: mode
                        )
                        .padding(.bottom, 4)
                        .id(LineBlogReadingPlace.header)

                        ForEach(lead == nil ? layout.blocks[...] : layout.blocks.dropFirst()) { block in
                            LineBlogBlockView(
                                block: block, display: display, pictographs: pictographs, open: open)
                        }

                        LineBlogArticleFooter(
                            response: response, comments: comments, display: display, summaries: summaries,
                            show: show
                        )
                        .padding(.top, 12)
                        .id(LineBlogReadingPlace.footer)
                    }
                    .scrollTargetLayout()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
            }
            .onScrollTargetVisibilityChange(idType: Int.self, threshold: 0.01) { visible in
                place.see(visible, in: display)
            }
            .onChange(of: display) {
                // The text above changes height with the languages shown, so
                // the block being read is put back at the top.
                if let block = place.topBlock(beforeChangeTo: display) {
                    proxy.scrollTo(block, anchor: .top)
                }
            }
        }
        .readableContentWidth()
        .refreshableScreen {
            await reload()
            // Tries again the pictographs that could not be loaded.
            await pictographs.load(layout.pictographs, with: loader, displayScale: displayScale)
        }
        .task(id: layout.pictographs) {
            await pictographs.load(layout.pictographs, with: loader, displayScale: displayScale)
        }
        .mediaViewer(item: $openedPicture, in: layout.pictures) { picture in
            picture.source
        } label: { picture in
            LineBlogPictureLabel.text(for: picture)
        } caption: { picture in
            LineBlogPictureCaption(picture: picture)
        }
    }

    /// Whether a picture can fill the screen's width and leave the title in
    /// sight: on a phone held upright or a narrow window, not in the wide
    /// layout's column or on a phone on its side.
    private var fillsWidth: Bool {
        screenLayout == .compact && verticalSizeClass != .compact
    }

    private func open(_ picture: LineBlogPicture) {
        openedPicture = picture
    }
}

#if DEBUG
    #Preview("English translations") {
        if let response = LineBlogPreviewData.response {
            NavigationStack {
                LineBlogArticleContent(
                    response: response, layout: LineBlogArticleLayout(article: response.post),
                    display: .both(.en), mode: .constant(.both), comments: nil,
                    summaries: LineBlogPreviewData.summaries, notice: nil, reload: {}, show: { _ in })
            }
            .environment(\.mediaImageLoader, LineBlogPreviewData.loader)
        }
    }

    #Preview("Only the title is translated") {
        if let response = LineBlogPreviewData.titleOnlyResponse {
            NavigationStack {
                LineBlogArticleContent(
                    response: response, layout: LineBlogArticleLayout(article: response.post),
                    display: .both(.en), mode: .constant(.both), comments: nil,
                    summaries: [], notice: nil, reload: {}, show: { _ in })
            }
            .environment(\.mediaImageLoader, LineBlogPreviewData.loader)
        }
    }

    #Preview("Saved copy, no translations") {
        if let response = LineBlogPreviewData.response {
            NavigationStack {
                LineBlogArticleContent(
                    response: response, layout: LineBlogArticleLayout(article: response.post),
                    display: .original, mode: nil, comments: nil,
                    summaries: [], notice: .saved(fetchedAt: Date(timeIntervalSince1970: 1_794_000_000)),
                    reload: {}, show: { _ in })
            }
            .environment(\.mediaImageLoader, LineBlogPreviewData.loader)
        }
    }
#endif
