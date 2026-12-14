import KanoNaviCore
import SwiftUI

/// A participation work as a card on a shelf or grid: its cover over its
/// title, date and what Kano did on it.
struct WorksParticipationCard: View {
    let work: WorksParticipation

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            WorksCoverArt(image: work.cover)
            Text(verbatim: work.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            Text(verbatim: WorksDateFormat.date(work.date, locale: locale))
                .font(.footnote)
                .foregroundStyle(.secondary)
            WorksParticipationMarks(work: work)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
