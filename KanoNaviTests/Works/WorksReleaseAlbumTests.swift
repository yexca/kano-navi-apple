import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// What the album page shows for the edition picked.
struct WorksReleaseAlbumTests {
    private let shared = [WorksFixtures.track(no: 1), WorksFixtures.track(no: 2)]
    private let front = WorksFixtures.image("front.jpg")
    private let back = WorksFixtures.image("back.jpg")

    private func files(_ images: [WorksImage]) -> [String] {
        images.map(\.url.lastPathComponent)
    }

    @Test func opensOnTheFirstEditionWithTheShelfCoverAndEveryTrack() throws {
        let release = try WorksFixtures.release(
            id: "r", date: "2020-03-04", covers: [front, back], tracks: shared,
            editions: [
                WorksFixtures.edition(covers: [back], tracks: shared),
                // An early release of one track in the same sleeve.
                WorksFixtures.edition(covers: [front], tracks: [shared[0]]),
                WorksFixtures.edition(covers: [front], tracks: shared),
            ])

        #expect(WorksReleaseAlbum.openingEdition(of: release) == 2)
        #expect(WorksReleaseAlbum(release: release, editionIndex: nil).edition?.index == 2)
    }

    @Test func opensOnTheShelfCoverElseOnTheFirstEdition() throws {
        let partial = try WorksFixtures.release(
            id: "r", date: "2020-03-04", covers: [front], tracks: shared,
            editions: [
                WorksFixtures.edition(covers: [back], tracks: shared),
                WorksFixtures.edition(covers: [front], tracks: [shared[0]]),
            ])
        let coverless = try WorksFixtures.release(
            id: "s", date: "2020-03-04", tracks: shared,
            editions: [WorksFixtures.edition(), WorksFixtures.edition()])

        #expect(WorksReleaseAlbum.openingEdition(of: partial) == 1)
        #expect(WorksReleaseAlbum.openingEdition(of: coverless) == 0)
    }

    @Test func thePickedEditionBringsItsCoversTracksAndDiscs() throws {
        let longer = shared + [WorksFixtures.track(disc: 2, no: 1, discLabel: "DVD")]
        let release = try WorksFixtures.release(
            id: "r", date: "2020-03-04", covers: [front, back, WorksFixtures.image("booklet.jpg")],
            disc: WorksFixtures.image("shelf.png"), tracks: shared,
            discs: [WorksFixtures.discImage(1, "disc1.png")],
            editions: [
                WorksFixtures.edition(
                    covers: [front], tracks: shared, discs: [WorksFixtures.discImage(1, "disc1.png")]),
                WorksFixtures.edition(
                    covers: [back, WorksFixtures.image("back-2.jpg")], tracks: longer,
                    discs: [WorksFixtures.discImage(2, "disc2.png")]),
            ])

        let album = WorksReleaseAlbum(release: release, editionIndex: 1)

        // The booklet and the shelf's disc belong to no edition, so every
        // edition shows them; the other edition's files are left to it.
        #expect(files(album.covers) == ["back.jpg", "back-2.jpg", "booklet.jpg"])
        #expect(files(album.discPhotos) == ["disc2.png", "shelf.png"])
        #expect(album.tracks.count == 3)
    }

    @Test func anEditionWithoutCoverOrTracksShowsTheReleases() throws {
        let release = try WorksFixtures.release(
            id: "r", date: "2020-03-04", covers: [front], tracks: shared,
            editions: [WorksFixtures.edition(covers: [front]), WorksFixtures.edition()])

        let album = WorksReleaseAlbum(release: release, editionIndex: 1)

        #expect(files(album.covers) == ["front.jpg"])
        #expect(album.tracks == release.tracks)
        #expect(album.details.isEmpty)
    }

    @Test func aReleaseWithoutEditionsShowsItsOwnRecord() throws {
        let release = try WorksFixtures.release(
            id: "r", date: "2020-03-04", covers: [front, back], tracks: shared,
            discs: [WorksFixtures.discImage(1, "disc1.png")])

        // An index left from a read that had editions.
        let album = WorksReleaseAlbum(release: release, editionIndex: 3)

        #expect(album.edition == nil)
        #expect(files(album.covers) == ["front.jpg", "back.jpg"])
        #expect(files(album.discPhotos) == ["disc1.png"])
        #expect(album.details.isEmpty)
    }

    @Test func detailsListWhatTheEditionHolds() throws {
        let release = try WorksFixtures.release(
            id: "r", date: "2020-03-04",
            editions: [
                WorksFixtures.edition(
                    catalog: "EXAM-1", bonuses: ["Booklet"],
                    storeBonuses: [WorksFixtures.storeBonus("Store A")],
                    stores: [WorksFixtures.storeListing(["spotify"])],
                    discs: [WorksFixtures.discImage(1, "disc1.png")]),
                WorksFixtures.edition(cancelled: true, stores: [WorksFixtures.storeListing([])]),
            ])

        #expect(
            WorksReleaseAlbum(release: release, editionIndex: 0).details == [
                .facts, .package, .discPhotos, .storeBonuses, .stores,
            ])
        #expect(WorksReleaseAlbum(release: release, editionIndex: 1).details == [.facts])
    }
}
