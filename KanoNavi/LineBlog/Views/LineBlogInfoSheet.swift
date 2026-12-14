import SwiftUI

/// What the article list folds behind its info button: what the archive is
/// and how it was recovered, whose its contents are, and the blog's
/// original address.
struct LineBlogInfoSheet: View {
    let originalBlogURL: URL

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            // A grouped form, unlike a Mac list, wraps its footer.
            Form {
                Section {
                    Text(.LineBlog.introBody)
                    Text(.LineBlog.commentsNote)
                    if let url = OutsideURL.web(originalBlogURL) {
                        LineBlogProvenanceLink(title: .LineBlog.originalBlogAddress, url: url)
                    }
                } footer: {
                    Text(.LineBlog.rightsNotice)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(.LineBlog.info)
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
            }
        }
        // A Mac sheet takes its content's ideal size, and a form has none,
        // so without one the sheet shows only its bar.
        .frame(idealWidth: 440, idealHeight: 360)
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            LineBlogInfoSheet(originalBlogURL: URL(string: "https://lineblog.me/example/")!)
        }
}
