import KanoNaviCore
import SwiftUI

/// A personal release in full: covers, label and catalog, tracks by disc,
/// disc photos, each edition, store bonuses and where to listen. Every
/// image opens the full-screen viewer over all of the release's pictures.
/// A wide window lays it out as an album page (`WorksReleaseWideDetail`).
struct WorksReleaseDetail: View {
    let release: WorksRelease
    let notice: DocumentNotice?
    let reload: () async -> Void

    @ContentLocaleSetting private var contentLocale
    @Environment(\.worksLayout) private var layout
    @State private var opened: WorksPicture?
    /// The index of the edition picked on the album page.
    @State private var pickedEdition: Int?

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
                WorksReleaseWideDetail(
                    release: release, facts: facts, notice: notice, pickedEdition: $pickedEdition,
                    reload: reload, open: open)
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
        WorksFact.facts(of: release)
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
