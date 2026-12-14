import KanoNaviCore
import SwiftUI

/// The timeline's kind menu in the toolbar: posts, replies, reposts or all
/// of them, as an inline picker, so the current one carries a checkmark. Its
/// icon is the chosen kind's, which sets it apart from the account filter
/// beside it.
struct PostKindMenu: View {
    @Binding var selection: PostArchiveKind

    var body: some View {
        Menu {
            Picker(selection: $selection) {
                ForEach(PostArchiveKind.menuOrder, id: \.self) { kind in
                    Label {
                        Text(kind.label)
                    } icon: {
                        Image(systemName: kind.symbol)
                    }
                    .tag(kind)
                }
            } label: {
                Text(.Posts.kind)
            }
            .pickerStyle(.inline)
        } label: {
            Label {
                Text(.Posts.kind)
            } icon: {
                Image(systemName: selection.symbol)
            }
        }
        // A Mac toolbar would otherwise name the menu after its symbol.
        .accessibilityLabel(Text(.Posts.kind))
        .accessibilityValue(Text(selection.label))
        .accessibilityIdentifier("posts.kind")
    }
}

#Preview {
    @Previewable @State var selection = PostArchiveKind.post
    NavigationStack {
        Text(verbatim: selection.rawValue)
            .toolbar {
                ToolbarItem(placement: .barLeading) {
                    PostKindMenu(selection: $selection)
                }
            }
    }
}
