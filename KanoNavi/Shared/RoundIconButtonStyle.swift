import SwiftUI

/// A small tinted circle around a button's icon. The circle stays small and
/// grows with the text size, but the button answers taps across at least 44 by
/// 44 points.
struct RoundIconButtonStyle: ButtonStyle {
    @ScaledMetric private var diameter = 28
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
            .frame(width: diameter, height: diameter)
            .background(
                isEnabled ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.quinary), in: .circle
            )
            .opacity(configuration.isPressed ? 0.5 : 1)
            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
            .contentShape(.rect)
    }
}
