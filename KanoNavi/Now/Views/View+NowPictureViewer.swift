import SwiftUI

extension View {
    /// Opens the image viewer while `opened` is set: over the profile's
    /// banner and avatar, captioned with the display name and which it is, or
    /// over the spotlight's cover, captioned with the spotlight's title.
    ///
    /// Put it above the board's layouts: turning an iPhone or resizing a
    /// window can swap one for the other, and a viewer inside one would close
    /// with it.
    func nowPictureViewer(_ opened: Binding<NowPicture?>, board: NowBoard) -> some View {
        mediaViewer(
            item: opened,
            in: opened.wrappedValue.map { NowPicture.viewed(from: $0, profile: board.profile) } ?? []
        ) { picture in
            MediaImageSource(url: picture.url)
        } label: { picture in
            Text(picture.role.name)
        } caption: { [displayName = board.profile.displayName, title = board.spotlight?.title] picture in
            switch picture.role {
            case .banner, .avatar:
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: displayName)
                        .font(.headline)
                    Text(picture.role.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .cover:
                if let title {
                    NowTitle(text: title, switchable: false)
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
