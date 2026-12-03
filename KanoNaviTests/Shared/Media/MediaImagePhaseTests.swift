import CoreGraphics
import Testing

@testable import KanoNavi

/// What a `MediaImage` draws when a load fails: a picture already on screen
/// stays, and a load with nothing on screen shows its failure.
struct MediaImagePhaseTests {
    /// A small decoded picture, as one already on screen.
    private static func picture() throws -> CGImage {
        let context = try #require(
            CGContext(
                data: nil, width: 4, height: 3, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        )
        return try #require(context.makeImage())
    }

    @Test(arguments: [MediaImageError.failed, .unavailable])
    func aPictureOnScreenStaysWhenALargerSizeFails(_ error: MediaImageError) throws {
        let picture = try Self.picture()

        let phase = MediaImagePhase.loaded(picture).afterFailedLoad(error)

        #expect(phase.image === picture)
    }

    @Test func aFirstLoadThatFailsOffersTryAgain() {
        let phase = MediaImagePhase.loading.afterFailedLoad(.failed)

        guard case .failed = phase else {
            Issue.record("Expected the failed state, got \(phase)")
            return
        }
    }

    @Test func aFirstLoadOfAMissingFileIsUnavailable() {
        let phase = MediaImagePhase.loading.afterFailedLoad(.unavailable)

        guard case .unavailable = phase else {
            Issue.record("Expected the unavailable state, got \(phase)")
            return
        }
    }
}
