import SwiftUI

/// An icon and title with a tight gap, for chips, marks and buttons.
///
/// In a list row the system's label styles set the icon in a column as wide
/// as a settings row's and draw it in the tint, whatever holds the label.
/// This one keeps its own gap and the label's own color everywhere. A title
/// that wraps keeps the icon on its first line. Safe in widgets.
public struct CompactLabelStyle: LabelStyle {
    private let spacing: CGFloat

    /// Creates a style with the gap between the icon and the title.
    public init(spacing: CGFloat = 4) {
        self.spacing = spacing
    }

    public func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: spacing) {
            configuration.icon
                .accessibilityHidden(true)
            configuration.title
        }
    }
}

extension LabelStyle where Self == CompactLabelStyle {
    /// A tight gap, for chips and marks in small text.
    public static var compact: CompactLabelStyle { CompactLabelStyle() }

    /// A slightly wider gap, for a button's logo or symbol and its title.
    public static var compactButton: CompactLabelStyle { CompactLabelStyle(spacing: 6) }
}
