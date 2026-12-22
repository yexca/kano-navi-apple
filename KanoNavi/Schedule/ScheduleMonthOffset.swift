import SwiftUI

/// Moves the List mode's months down by `offset`, recording where they are
/// drawn on each frame of an animation.
@Animatable
struct ScheduleMonthOffset: ViewModifier {
    var offset: CGFloat
    @AnimatableIgnored let drawn: ScheduleMonthDrawnOffset

    func body(content: Content) -> some View {
        drawn.update(offset)
        return content.offset(y: offset)
    }
}
