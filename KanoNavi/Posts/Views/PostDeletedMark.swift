import KanoNaviComponents
import SwiftUI

/// The quiet mark of a post X no longer has, in place of its X button, and
/// of such a quote, in its header. VoiceOver and the pointer's help say
/// "Deleted from X".
struct PostDeletedMark: View {
    var body: some View {
        ComponentChip(title: .Posts.deleted, systemImage: "trash", tint: .gray)
            .help(Text(.Posts.deletedFromX))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(.Posts.deletedFromX))
    }
}
