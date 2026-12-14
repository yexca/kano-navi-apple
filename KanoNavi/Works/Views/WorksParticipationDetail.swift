import KanoNaviCore
import SwiftUI

/// A participation work in full: its cover, what Kano did on it, where it
/// came out, the tracks she took part in, the whole track list and the
/// page the record follows. A wide window sets the cover, facts and page
/// beside the tracks (`WorksDetailColumns`).
struct WorksParticipationDetail: View {
    let work: WorksParticipation
    let notice: DocumentNotice?
    let reload: () async -> Void

    @ContentLocaleSetting private var contentLocale
    @Environment(\.worksLayout) private var layout
    @State private var opened: WorksPicture?

    var body: some View {
        let contentLocale = contentLocale
        let title = work.title
        let tracks = WorksParticipationTracks(work)
        Group {
            switch layout {
            case .list:
                List {
                    WorksNoticeSection(notice: notice, reload: reload)
                    Section {
                        WorksParticipationHeader(work: work, open: open)
                        ForEach(facts) { fact in
                            WorksFactRow(fact: fact)
                        }
                    }
                    WorksParticipationTrackSections(tracks: tracks)
                    if let source {
                        Section {
                            WorksSourceLinkRow(url: source)
                        }
                    }
                }
                .readableContentWidth()
            case .shelves:
                WorksDetailColumns {
                    WorksNoticeSection(notice: notice, reload: reload)
                } summary: {
                    WorksParticipationHeader(work: work, open: open)
                    ForEach(facts) { fact in
                        WorksFactRow(fact: fact)
                    }
                    if let source {
                        WorksSourceLinkRow(url: source)
                    }
                } record: {
                    WorksParticipationTrackSections(tracks: tracks)
                }
            }
        }
        .refreshableScreen {
            await reload()
        }
        .navigationTitle(Text(verbatim: work.title))
        .mediaViewer(item: $opened, in: gallery.pictures) { picture in
            picture.source
        } label: { picture in
            Text(verbatim: WorksImageCaption.title(of: picture.image, in: contentLocale) ?? title)
        } caption: { picture in
            WorksImageCaption(image: picture.image, fallbackTitle: title)
        }
    }

    private var source: URL? {
        OutsideURL.web(work.sourceURL)
    }

    private var gallery: WorksGallery {
        WorksGallery(images: [work.cover].compactMap(\.self))
    }

    private var facts: [WorksFact] {
        [
            WorksFact.plain(.label, work.label),
            WorksFact.plain(.event, work.event),
            WorksFact.plain(.catalog, work.catalog),
        ].compactMap(\.self)
    }

    private func open(_ image: WorksImage) {
        opened = gallery.picture(for: image)
    }
}

#Preview {
    NavigationStack {
        WorksParticipationDetail(work: WorksPreviewData.works.participation[0], notice: nil) {}
    }
    .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
}
