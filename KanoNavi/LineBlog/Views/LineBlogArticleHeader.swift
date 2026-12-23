import KanoNaviComponents
import SwiftUI

/// The top of an article: when it was published in Japan time, its title,
/// and for an article with a translation the choice of languages, with a
/// Machine Translation mark while a translation shows.
struct LineBlogArticleHeader: View {
    let title: LineBlogTitle
    let published: Date
    /// The reading mode, or `nil` for an article without a translation.
    let mode: Binding<LineBlogReadingMode>?

    @Environment(\.locale) private var locale
    @Environment(\.screenLayout) private var screenLayout

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: JSTTimeFormat.dateTime(published, locale: locale, includesYear: true))
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)

                LineBlogArticleTitle(title: title)
            }

            if let mode {
                VStack(alignment: .leading, spacing: 8) {
                    LineBlogReadingModePicker(mode: mode)
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(maxWidth: screenLayout == .wide ? 320 : .infinity, alignment: .leading)
                    if mode.wrappedValue != .original {
                        Label {
                            Text(.LineBlog.machineTranslation)
                        } icon: {
                            Image(systemName: "translate")
                        }
                        .labelStyle(.compact)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
