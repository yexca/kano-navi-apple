import SwiftUI

/// A titled block of a release's detail in a wide window: the title, and
/// its content on a quiet rounded ground.
struct WorksDetailCard<Content: View>: View {
    let title: Text
    /// Which part of the release the block shows, quiet beside the title.
    var subtitle: Text?
    var footer: Text?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                title
                    .font(.title3.weight(.semibold))
                if let subtitle {
                    subtitle
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.fill.quinary, in: .rect(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(.separator.opacity(0.6))
            }
            if let footer {
                footer
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
