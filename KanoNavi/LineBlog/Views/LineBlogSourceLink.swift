import KanoNaviComponents
import SwiftUI

/// One of an article's sources by name alone.
struct LineBlogSourceLink: View {
    let title: LocalizedStringResource
    let url: URL

    var body: some View {
        Link(destination: url) {
            Label {
                Text(title)
                    .multilineTextAlignment(.leading)
            } icon: {
                Image(systemName: "arrow.up.right.square")
            }
            .labelStyle(.compact)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
    }
}
