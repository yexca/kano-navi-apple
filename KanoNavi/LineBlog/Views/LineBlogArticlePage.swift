import KanoNaviCore
import SwiftUI

/// One article: loading, the article itself, the not-found state for a
/// number the archive does not have, or the reason it could not be read.
struct LineBlogArticlePage: View {
    let client: APIClient
    let index: DocumentModel<LineBlogIndexRequest>
    let articleID: String
    /// Replaces the article on screen with a neighbour.
    let show: (String) -> Void

    @State private var model: DocumentModel<LineBlogPostRequest>
    @State private var comments: DocumentModel<LineBlogCommentsRequest>
    @AppStorage(AppSettings.lineBlogReadingModeKey) private var mode = LineBlogReadingMode.both
    /// The article a link in the text asked for.
    @State private var linkedArticleID: String?
    @ContentLocaleSetting private var contentLocale
    @Environment(\.locale) private var locale

    init(
        client: APIClient, index: DocumentModel<LineBlogIndexRequest>, articleID: String,
        show: @escaping (String) -> Void
    ) {
        self.client = client
        self.index = index
        self.articleID = articleID
        self.show = show
        _model = State(
            initialValue: DocumentModel(client: client, request: LineBlogPostRequest(id: articleID)))
        _comments = State(
            initialValue: DocumentModel(
                client: client, request: LineBlogCommentsRequest(articleID: articleID)))
    }

    var body: some View {
        ZStack {
            if let response = model.value {
                let layout = LineBlogArticleLayout(article: response.post)
                let offersTranslation = LineBlogTranslationDisplay.isOffered(
                    content: contentLocale, title: response.post.title, layout: layout)
                LineBlogArticleContent(
                    response: response, layout: layout,
                    display: LineBlogTranslationDisplay(
                        content: contentLocale, isOffered: offersTranslation, mode: mode),
                    mode: offersTranslation ? $mode : nil, comments: comments.value?.comments,
                    summaries: index.value?.posts ?? [], notice: model.notice, reload: reload,
                    show: show
                )
                .toolbar {
                    if offersTranslation {
                        ToolbarItem(placement: .primaryAction) {
                            LineBlogReadingModeMenu(mode: $mode)
                        }
                    }
                }
                .navigationTitle(Text(verbatim: dateTitle(response.post.published)))
            } else if LineBlogArticleFailure.isNotFound(model.failure) {
                LineBlogNotFoundView()
            } else {
                DocumentUnavailableView(reason: model.failureReason, reload: model.reload)
            }
        }
        .inlineNavigationTitle()
        .task {
            await model.load()
        }
        .task(id: hasComments) {
            // A failed read leaves the row that opens the comments' screen.
            if hasComments {
                await comments.load()
            }
        }
        .environment(\.openURL, OpenURLAction(handler: open))
        .navigationDestination(item: $linkedArticleID) { id in
            LineBlogArticleScreen(client: client, index: index, articleID: id)
        }
    }

    /// Whether the article is on screen and may have comments to show under
    /// it: a copy cached before the service counted them does not say.
    private var hasComments: Bool {
        guard let post = model.value?.post else { return false }
        return post.commentCount != 0
    }

    private func reload() async {
        await model.reload()
        if hasComments {
            await comments.reload()
        }
    }

    /// Routes a tapped link: an archived article is pushed here, a web page
    /// goes to the system, anything else is dropped.
    private func open(_ url: URL) -> OpenURLAction.Result {
        switch LineBlogLinkTarget(opened: url) {
        case .article(let id)?:
            linkedArticleID = id
            return .handled
        case .outside?:
            return .systemAction
        case nil:
            return .discarded
        }
    }

    /// The Japan date the article was published on, for the bar.
    private func dateTitle(_ published: Date) -> String {
        published.formatted(
            Date.FormatStyle(
                date: .abbreviated, time: .omitted, locale: locale,
                calendar: Calendar(identifier: .gregorian),
                timeZone: JapanDate.timeZone))
    }
}
