import SwiftUI

extension EnvironmentValues {
    /// The Works layout for the window's width and the text size; see
    /// `WorksLayout.forScreen(_:isAccessibilitySize:)`.
    var worksLayout: WorksLayout {
        WorksLayout.forScreen(screenLayout, isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
    }
}
