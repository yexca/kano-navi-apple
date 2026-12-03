import SwiftUI

/// The muted line that opens a reposted post: "Reposted by" and the
/// accounts of Kano's that reposted it, as one list in the locale's form.
struct PostRepostLabel: View {
    /// Handles without `@`, first sighting first.
    let accounts: [String]

    @Environment(\.locale) private var locale

    var body: some View {
        Label {
            Text(.Posts.repostedBy(PostMark.accountList(accounts, locale: locale)))
        } icon: {
            Image(systemName: "arrow.2.squarepath")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
}
