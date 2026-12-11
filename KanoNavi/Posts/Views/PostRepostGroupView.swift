import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The reposts one account made in a row on one Japan day, newest first: a
/// line naming the account, with the count and the time span when there
/// are several, then the reposted statuses, the first two at once and the
/// rest on request.
struct PostRepostGroupView: View {
    let reposts: [PostRepostCard]
    /// Opens the viewer over a status's images.
    let openImage: (PostGallery, PostImage) -> Void

    /// How many reposts show before the rest are asked for.
    static let shownAtFirst = 2

    @State private var showsAll = false

    @Environment(\.locale) private var locale

    var body: some View {
        let hidden = reposts.count - Self.shownAtFirst
        let shown = showsAll || hidden <= 0 ? reposts : Array(reposts.prefix(Self.shownAtFirst))
        VStack(alignment: .leading, spacing: 12) {
            header
            ForEach(shown) { repost in
                if repost.id != shown.first?.id {
                    Divider()
                }
                PostRepostRow(repost: repost, openImage: openImage)
            }
            if hidden > 0 {
                Button {
                    withAnimation {
                        showsAll.toggle()
                    }
                } label: {
                    Label {
                        Text(showsAll ? .Posts.showFewer : .Posts.showMore(hidden))
                    } icon: {
                        Image(systemName: showsAll ? "chevron.up" : "chevron.down")
                    }
                }
                .buttonStyle(.compactLink)
                .font(.subheadline)
            }
        }
        .padding(.vertical, 12)
    }

    private var header: some View {
        FlowLayout(spacing: 6) {
            Label {
                Text(who)
            } icon: {
                Image(systemName: "arrow.2.squarepath")
            }
            Text(verbatim: time)
                .monospacedDigit()
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var who: LocalizedStringResource {
        let account = "@" + (reposts.first?.account ?? "")
        return reposts.count > 1 ? .Posts.repostedCount(account, reposts.count) : .Posts.reposted(account)
    }

    /// The reposts' Japan date and the span of their times, one time when
    /// they share it.
    private var time: String {
        guard let newest = reposts.first?.repostedAt, let oldest = reposts.last?.repostedAt else { return "" }
        return JSTTimeFormat.dateTimeSpan(oldest, newest, locale: locale)
    }
}
