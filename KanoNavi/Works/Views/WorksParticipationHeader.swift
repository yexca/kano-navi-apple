import KanoNaviCore
import SwiftUI

/// The top of a participation work: its cover large, then title, date and
/// what Kano did on it.
struct WorksParticipationHeader: View {
    let work: WorksParticipation
    let open: (WorksImage) -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorksHeroCover(image: work.cover, title: work.title, open: open)
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: work.title)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: WorksDateFormat.date(work.date, locale: locale))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                WorksParticipationMarks(work: work)
            }
        }
        .padding(.vertical, 4)
    }
}
