import SwiftUI

/// Part of an edition's card under a small title.
struct WorksLabeledBlock<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
            content
        }
    }
}
