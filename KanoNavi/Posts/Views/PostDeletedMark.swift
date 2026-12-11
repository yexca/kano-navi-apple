import KanoNaviComponents
import SwiftUI

/// The quiet mark of a post X no longer has, in place of its X button, and
/// of such a quote, status or repost, in its header. VoiceOver and the
/// pointer's help say what X no longer has, "Deleted from X" for a post.
struct PostDeletedMark: View {
    var label: LocalizedStringResource = .Posts.deletedFromX

    var body: some View {
        ComponentChip(title: .Posts.deleted, systemImage: "trash", tint: .gray)
            .help(Text(label))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(label))
    }
}
