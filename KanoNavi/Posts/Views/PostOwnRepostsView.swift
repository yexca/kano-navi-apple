import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The own accounts' reposts of an own post, under it, oldest first: the
/// repeat mark, "@account reposted" and the repost's time, with the year when
/// it is not the post's.
struct PostOwnRepostsView: View {
    let lines: [PostOwnRepostLine]
    /// The post's time.
    let reference: Date

    @Environment(\.locale) private var locale

    var body: some View {
        if lines.isEmpty == false {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(lines) { line in
                    FlowLayout(spacing: 6) {
                        Label {
                            Text(.Posts.reposted("@" + line.account))
                        } icon: {
                            Image(systemName: "arrow.2.squarepath")
                        }
                        Text(
                            verbatim: JSTTimeFormat.dateTime(
                                line.repostedAt, besides: reference, locale: locale)
                        )
                        .monospacedDigit()
                        if line.isDeletedOnX {
                            PostDeletedMark(label: .Posts.repostDeletedFromX)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }
}
