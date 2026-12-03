import CoreGraphics

/// What a `MediaImage` has to draw.
nonisolated enum MediaImagePhase {
    /// Nothing yet: the placeholder.
    case loading
    /// The decoded image, possibly a smaller copy while a larger one loads.
    case loaded(CGImage)
    /// The server does not have the file, or it is not an image.
    case unavailable
    /// The file could not be fetched; trying again may work.
    case failed

    var image: CGImage? {
        if case .loaded(let image) = self { image } else { nil }
    }

    /// What to draw after a load fails with `error`. A picture already on
    /// screen, such as a smaller copy while a larger size loads, stays:
    /// the larger size is tried again the next time the image appears or
    /// changes size. With nothing on screen the failure shows.
    func afterFailedLoad(_ error: MediaImageError) -> MediaImagePhase {
        if image != nil {
            return self
        }
        return switch error {
        case .unavailable: .unavailable
        case .failed: .failed
        }
    }
}
