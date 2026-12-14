import SwiftUI

/// A participation work's tracks as list sections: Kano's tracks with the
/// whole list folded under them when she is on some tracks only, else the
/// whole list.
struct WorksParticipationTrackSections: View {
    let tracks: WorksParticipationTracks

    var body: some View {
        if tracks.separatesKanoTracks {
            Section {
                ForEach(tracks.kano.enumerated(), id: \.offset) { _, track in
                    WorksParticipationTrackRow(
                        track: track, showsDisc: tracks.isMultiDisc, showsKanoMark: false)
                }
            } header: {
                Text(.Works.kanoTracks)
            }
            Section {
                DisclosureGroup {
                    WorksParticipationTrackRows(discs: tracks.discs)
                } label: {
                    Text(.Works.fullTrackList(tracks.total))
                }
            }
        } else {
            Section {
                WorksParticipationTrackRows(discs: tracks.discs)
            } header: {
                Text(.Works.trackCount(tracks.total))
            }
        }
    }
}
