import Foundation
import KanoNaviCore

/// What a release's album page shows with one of its editions picked: that
/// edition's covers, tracks and details in place of the release's own.
nonisolated struct WorksReleaseAlbum: Equatable, Sendable {
    /// One part of the picked edition's details, in the order shown.
    enum Detail: Sendable {
        /// Its facts, and that it was cancelled.
        case facts
        /// What the package holds beyond the disc.
        case package
        case discPhotos
        case storeBonuses
        case stores
    }

    /// The edition picked, or `nil` for a release sold in one plain version.
    let edition: WorksEditionSummary?
    /// The edition's covers, then those no edition names as its own; the
    /// release's first when that leaves none. The first is shown large.
    let covers: [WorksImage]
    /// The edition's full track list.
    let tracks: [WorksTrack]
    /// The edition's discs, then the release's disc photos no edition shows.
    let discPhotos: [WorksImage]

    /// The page with the edition at `editionIndex` picked; an index the
    /// release has no edition for picks the one the page opens on.
    init(release: WorksRelease, editionIndex: Int?) {
        let summaries = WorksEditionSummary.summaries(of: release)
        let index = editionIndex.flatMap { summaries.indices.contains($0) ? $0 : nil }
        let picked = (index ?? Self.openingEdition(of: release)).map { summaries[$0] }
        edition = picked

        let covers = Self.pictures(
            picked?.edition.covers ?? [],
            adding: release.covers, notIn: release.editions.flatMap(\.covers))
        self.covers = covers.isEmpty ? Array(release.covers.prefix(1)) : covers
        discPhotos = Self.pictures(
            picked?.edition.discs.map(\.image) ?? [],
            adding: WorksGallery.discPhotos(of: release),
            notIn: release.editions.flatMap(\.discs).map(\.image))
        tracks = picked?.tracks ?? release.tracks
    }

    /// The parts of the edition's details that hold something.
    var details: [Detail] {
        guard let edition else { return [] }
        let record = edition.edition
        var details: [Detail] = []
        if record.cancelled || edition.facts.isEmpty == false {
            details.append(.facts)
        }
        if record.bonuses.isEmpty == false || record.bonusImages.isEmpty == false {
            details.append(.package)
        }
        if discPhotos.isEmpty == false {
            details.append(.discPhotos)
        }
        if record.storeBonuses.isEmpty == false {
            details.append(.storeBonuses)
        }
        if record.stores.contains(where: { $0.links.isEmpty == false }) {
            details.append(.stores)
        }
        return details
    }

    /// The edition the page opens on, so that it opens on the cover the
    /// shelf shows: the first one with that cover and every shared track,
    /// else the first with that cover, else the first.
    static func openingEdition(of release: WorksRelease) -> Int? {
        let editions = release.editions
        guard editions.isEmpty == false else { return nil }
        let withCover = editions.indices.filter { index in
            release.covers.first.map { $0.url == editions[index].covers.first?.url } ?? false
        }
        let complete = withCover.first { index in
            editions[index].tracks.isEmpty || editions[index].tracks.starts(with: release.tracks)
        }
        return complete ?? withCover.first ?? 0
    }

    /// `own`, then those of `shared` whose file is not among `claimed`, each
    /// file once.
    private static func pictures(
        _ own: [WorksImage], adding shared: [WorksImage], notIn claimed: [WorksImage]
    ) -> [WorksImage] {
        let claimedFiles = Set(claimed.map(\.url))
        return WorksGallery(images: own + shared.filter { claimedFiles.contains($0.url) == false })
            .pictures.map(\.image)
    }
}
