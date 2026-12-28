import SwiftUI

/// The banner, the avatar or a cover as a button that opens the viewer on
/// it; the bare label, hidden from VoiceOver, when there is no such image.
struct NowPictureButton<Label: View>: View {
    let role: NowPicture.Role
    let url: URL?
    /// The picture the viewer shows; the button sets it.
    @Binding var opened: NowPicture?
    @ViewBuilder let label: Label

    var body: some View {
        if let url {
            Button {
                opened = NowPicture(role: role, url: url)
            } label: {
                label
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(role.name))
            .accessibilityAddTraits(.isImage)
            .accessibilityHint(Text(.Now.openImageHint))
            .accessibilityIdentifier("now.picture." + role.rawValue)
        } else {
            label
                .accessibilityHidden(true)
        }
    }
}
