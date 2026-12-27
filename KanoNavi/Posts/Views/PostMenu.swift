import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The context menu of a post, a quote or a shown status: opens it on its
/// platform, copies the wording on screen, and copies or shares its link. A
/// post without a web address offers only its wording.
struct PostMenu: View {
    let url: URL?
    let isBilibili: Bool
    let text: NowContentText?
    /// Whether the original shows instead of the translation.
    let showsOriginal: Bool

    @AppStorage(AppSettings.contentLanguageKey) private var contentLanguage: ContentLanguage = .system
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let url {
            Button {
                openURL(url)
            } label: {
                Label {
                    Text(.Posts.openPost)
                } icon: {
                    (isBilibili ? PlatformLogo.bilibili : PlatformLogo.x).image
                }
            }
        }
        if let text {
            Button(.Posts.copyText, systemImage: "doc.on.doc") {
                let resolved = text.resolved(for: contentLanguage, interfaceLocale: locale)
                Pasteboard.copy(showsOriginal ? resolved.original : resolved.text)
            }
        }
        if let url {
            Button(.Posts.copyLink, systemImage: "link") {
                Pasteboard.copy(url)
            }
            ShareLink(item: url) {
                Label(.Posts.share, systemImage: "square.and.arrow.up")
            }
        }
    }
}
