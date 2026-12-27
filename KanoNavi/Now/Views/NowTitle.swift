import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// A title or text from the API in the content language. A translation shows
/// a small mark naming its origin; when `switchable`, the mark switches to
/// the original wording in place.
struct NowTitle: View {
    let text: NowContentText
    var switchable = false
    /// Whether the web addresses in the wording open when tapped.
    var linksAddresses = false
    /// Whether the original shows, kept by the view around this one when it
    /// uses the wording on screen too; else this view keeps it.
    var original: Binding<Bool>?

    @AppStorage(AppSettings.contentLanguageKey) private var contentLanguage: ContentLanguage = .system
    @Environment(\.locale) private var locale
    @State private var ownShowsOriginal = false

    private var showsOriginal: Bool {
        get { original?.wrappedValue ?? ownShowsOriginal }
        nonmutating set {
            if let original {
                original.wrappedValue = newValue
            } else {
                ownShowsOriginal = newValue
            }
        }
    }

    var body: some View {
        let resolved = text.resolved(for: contentLanguage, interfaceLocale: locale)
        VStack(alignment: .leading, spacing: 4) {
            wording(showsOriginal ? resolved.original : resolved.text)
                .fixedSize(horizontal: false, vertical: true)

            if resolved.isTranslation {
                mark(for: resolved)
            }
        }
    }

    private func wording(_ wording: String) -> Text {
        linksAddresses ? Text(WebAddressLinks.linked(wording)) : Text(verbatim: wording)
    }

    private func mark(for resolved: ResolvedContentText) -> some View {
        NowFlowLayout(spacing: 8) {
            TranslationMark(origin: resolved.origin)

            if switchable {
                Button(showsOriginal ? .Now.showTranslation : .Now.showOriginal) {
                    showsOriginal.toggle()
                }
                .buttonStyle(.borderless)
            }
        }
        .font(.caption)
    }
}
