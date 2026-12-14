import KanoNaviCore
import SwiftUI

/// A track list in a wide window: disc headings and tracks as rows on one
/// card, a hairline between them.
struct WorksTrackStack: View {
    let tracks: [WorksTrack]

    var body: some View {
        let entries = WorksTrackList.entries(of: WorksTrackList.discs(of: tracks))
        VStack(alignment: .leading, spacing: 0) {
            ForEach(entries) { entry in
                if entry.id != entries.first?.id {
                    Divider()
                }
                Group {
                    switch entry.content {
                    case .disc(let number, let label):
                        WorksDiscHeading(number: number, label: label)
                            .padding(.top, entry.id == entries.first?.id ? 0 : 8)
                    case .track(let track):
                        WorksTrackRow(track: track)
                    }
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
