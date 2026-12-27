import Foundation

/// Makes the web addresses written in API text, such as a post's, open when
/// tapped.
///
/// Only an address written out with `http://` or `https://` counts, and it
/// ends at the first character an address cannot hold, so Japanese or
/// Chinese text right after it stays text. Each address passes `OutsideURL`.
nonisolated enum WebAddressLinks {
    /// An address in the ASCII characters RFC 3986 allows. Built on each use,
    /// since a `Regex` is not `Sendable`.
    private static var address: Regex<Substring> {
        /https?:\/\/[A-Za-z0-9\-._~:\/?#\[\]@!$&'()*+,;=%]+/.ignoresCase()
    }

    /// `text` as it is, with each web address in it a link.
    static func linked(_ text: String) -> AttributedString {
        guard text.contains("://") else { return AttributedString(text) }
        var linked = AttributedString()
        var rest = Substring(text)
        while let match = rest.firstMatch(of: address) {
            let written = trimmed(match.output)
            linked += AttributedString(rest[..<match.range.lowerBound])
            var link = AttributedString(written)
            link.link = OutsideURL.web(URL(string: String(written)))
            linked += link
            rest = rest[written.endIndex...]
        }
        return linked + AttributedString(rest)
    }

    /// `address` without the punctuation that ends the sentence around it: a
    /// closing bracket stays only when the address opens it.
    private static func trimmed(_ address: Substring) -> Substring {
        var address = address
        while let last = address.last {
            let isSentenceEnd: Bool
            switch last {
            case ".", ",", ":", ";", "!", "?", "'": isSentenceEnd = true
            case ")": isSentenceEnd = isUnopened(")", after: "(", in: address)
            case "]": isSentenceEnd = isUnopened("]", after: "[", in: address)
            default: isSentenceEnd = false
            }
            guard isSentenceEnd else { break }
            address.removeLast()
        }
        return address
    }

    private static func isUnopened(
        _ closing: Character, after opening: Character, in address: Substring
    ) -> Bool {
        address.count { $0 == closing } > address.count { $0 == opening }
    }
}
