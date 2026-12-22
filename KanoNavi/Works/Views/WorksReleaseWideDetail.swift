import KanoNaviCore
import SwiftUI

/// A personal release in a wide window, laid out like an album page: the
/// banner (`WorksReleaseBanner`), which holds the editions to pick from when
/// there are several, then the picked edition's tracks beside a column of its
/// details and where to listen, then the store bonuses. A window too narrow
/// for the column beside the tracks puts it below them.
///
/// Nothing on the page is lazy, so its height never changes while it scrolls
/// (see `WorksTileGrid`).
struct WorksReleaseWideDetail: View {
    let release: WorksRelease
    let facts: [WorksFact]
    let notice: DocumentNotice?
    /// The index of the edition picked, or `nil` for the one the page opens on.
    @Binding var pickedEdition: Int?
    let reload: () async -> Void
    let open: (WorksImage) -> Void

    @State private var width: CGFloat = 0

    /// Wide enough to read as a page rather than a stretched list.
    private static let maxContentWidth: CGFloat = 1180
    private static let padding: CGFloat = 24

    var body: some View {
        let album = WorksReleaseAlbum(release: release, editionIndex: pickedEdition)
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if let notice {
                    DocumentStatusNotice(notice: notice, reload: reload)
                }
                WorksReleaseBanner(release: release, album: album, facts: facts, pick: pick, open: open)
                WorksReleaseColumns(
                    release: release, album: album, width: width - Self.padding * 2, open: open)
                if release.storeBonuses.isEmpty == false {
                    WorksStoreBonusCard(
                        bonuses: release.storeBonuses, isForAnyEdition: release.editions.count > 1,
                        releaseTitle: release.title, open: open)
                }
            }
            .padding(Self.padding)
            .frame(maxWidth: Self.maxContentWidth)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { newWidth in
                width = newWidth
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func pick(_ index: Int) {
        pickedEdition = index
    }
}
