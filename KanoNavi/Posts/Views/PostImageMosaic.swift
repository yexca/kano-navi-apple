import SwiftUI

/// Two to four images of a post in one block of a fixed height, as the wide
/// layout draws them: side by side, the first beside the other two stacked,
/// or two by two. Each tile crops its image to fill its share; the last
/// counts the images not drawn.
struct PostImageMosaic: View {
    /// The images drawn, two to four.
    let images: [PostImage]
    /// Images not drawn after the last one.
    let hiddenCount: Int
    let height: CGFloat
    /// One image's tile.
    let tile: (PostImage, Int) -> PostImageTile

    private let spacing: CGFloat = 4

    var body: some View {
        Group {
            switch images.count {
            case 3:
                HStack(spacing: spacing) {
                    cell(0)
                    VStack(spacing: spacing) {
                        cell(1)
                        cell(2)
                    }
                }
            case 4...:
                VStack(spacing: spacing) {
                    HStack(spacing: spacing) {
                        cell(0)
                        cell(1)
                    }
                    HStack(spacing: spacing) {
                        cell(2)
                        cell(3)
                    }
                }
            default:
                HStack(spacing: spacing) {
                    ForEach(images.indices, id: \.self) { index in
                        cell(index)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
    }

    private func cell(_ index: Int) -> some View {
        tile(images[index], index == images.count - 1 ? hiddenCount : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
