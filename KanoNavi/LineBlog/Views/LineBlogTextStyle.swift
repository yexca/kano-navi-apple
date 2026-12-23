import SwiftUI

/// How a piece of running text is set: at reading size, or as a translation
/// under the article's own words, smaller and quieter than they are.
nonisolated enum LineBlogTextStyle: Sendable {
    case reading
    case translation
}
