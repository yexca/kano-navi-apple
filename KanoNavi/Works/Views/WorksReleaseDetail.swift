import KanoNaviCore
import SwiftUI

/// A personal release in full: covers, label and catalog, tracks by disc,
/// disc photos, each edition, store bonuses and where to listen. Every
/// image opens the full-screen viewer over all of the release's pictures.
/// A wide window sets the header and facts beside the rest
/// (`WorksDetailColumns`).
struct WorksReleaseDetail: View {
    let release: WorksRelease
    let notice: DocumentNotice?
    let reload: () async -> Void

    @ContentLocaleSetting private var contentLocale
    @Environment(\.worksLayout) private var layout
    @State private var opened: WorksPicture?

    var body: some View {
        let locale = contentLocale
        let title = release.title
        Group {
            switch layout {
            case .list:
                List {
                    WorksNoticeSection(notice: notice, reload: reload)
                    Section {
                        WorksReleaseHeader(release: release, open: open)
                        ForEach(facts) { fact in
                            WorksFactRow(fact: fact)
                        }
                    }
                    WorksReleaseRecordSections(release: release, open: open)
                }
                .readableContentWidth()
            case .shelves:
                WorksDetailColumns {
                    WorksNoticeSection(notice: notice, reload: reload)
                } summary: {
                    WorksReleaseHeader(release: release, open: open)
                    ForEach(facts) { fact in
                        WorksFactRow(fact: fact)
                    }
                } record: {
                    WorksReleaseRecordSections(release: release, open: open)
                }
            }
        }
        .refreshableScreen {
            await reload()
        }
        .navigationTitle(Text(verbatim: release.title))
        .mediaViewer(item: $opened, in: gallery.pictures) { picture in
            picture.source
        } label: { picture in
            Text(verbatim: WorksImageCaption.title(of: picture.image, in: locale) ?? title)
        } caption: { picture in
            WorksImageCaption(image: picture.image, fallbackTitle: title)
        }
    }

    private var gallery: WorksGallery {
        WorksGallery(release: release)
    }

    private var facts: [WorksFact] {
        [WorksFact.localized(.label, release.label), WorksFact.localized(.catalog, release.catalog)]
            .compactMap(\.self)
    }

    private func open(_ image: WorksImage) {
        opened = gallery.picture(for: image)
    }
}

#Preview {
    NavigationStack {
        WorksReleaseDetail(release: WorksPreviewData.works.personal[0], notice: nil) {}
    }
    .environment(\.mediaImageLoader, WorksPreviewData.imageLoader)
}
