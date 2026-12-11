import Foundation

/// A video the image viewer plays on a picture's page, the picture being
/// its still.
struct MediaVideo: Equatable {
    /// The service's copy of the file.
    var url: URL
    /// Plays over and over without sound, starting as its page shows, as a
    /// GIF does. Otherwise the video waits for the play button.
    var loops: Bool
}
