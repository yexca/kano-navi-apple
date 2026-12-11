import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The header of a later post of an own thread: a dot and its time, with
/// the date once the thread has run past its first Japan day, and the X
/// button or the Deleted mark.
struct PostThreadFollowHeader: View {
    let card: PostCard
    /// When the thread's first post was published.
    let threadStart: Date

    @Environment(\.locale) private var locale

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Circle()
                .fill(.tertiary)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            Text(verbatim: time)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if card.isDeletedOnX {
                PostDeletedMark()
            } else {
                PostOpenButton(card: card, showsName: false)
            }
        }
    }

    private var time: String {
        JapanDate.date(from: card.publishedAt) == JapanDate.date(from: threadStart)
            ? JSTTimeFormat.clockTime(card.publishedAt, locale: locale)
            : JSTTimeFormat.dateTime(card.publishedAt, locale: locale)
    }
}
