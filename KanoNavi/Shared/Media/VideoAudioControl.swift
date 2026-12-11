/// What a playing video asks of the device's audio: the session for
/// itself while it plays, and to give it back afterwards.
nonisolated protocol VideoAudioControl: Sendable {
    /// Called before a video starts. A video with sound sounds even with the
    /// ring switch off; a muted one, such as a GIF, leaves other apps' audio
    /// playing.
    func prepareForPlayback(withSound: Bool) async
    /// Called once no video is playing any more. Lets audio of other apps
    /// that the video interrupted, such as music, carry on.
    func releaseAfterPlayback() async
}
