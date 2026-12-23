import SwiftUI

extension View {
    /// Opens the image viewer over the profile's banner and avatar while
    /// `opened` is set, captioned with the display name and which it is.
    func nowProfileViewer(_ opened: Binding<NowPicture?>, profile: NowProfile) -> some View {
        mediaViewer(item: opened, in: NowPicture.profile(profile)) { picture in
            MediaImageSource(url: picture.url)
        } label: { picture in
            Text(picture.role.name)
        } caption: { [displayName = profile.displayName] picture in
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: displayName)
                    .font(.headline)
                Text(picture.role.name)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Opens the image viewer over the spotlight's cover while `opened` is
    /// set, captioned with the spotlight's title.
    func nowCoverViewer(_ opened: Binding<NowPicture?>, title: NowContentText) -> some View {
        mediaViewer(item: opened, in: opened.wrappedValue.map { [$0] } ?? []) { picture in
            MediaImageSource(url: picture.url)
        } label: { picture in
            Text(picture.role.name)
        } caption: { _ in
            NowTitle(text: title, switchable: false)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
