import Foundation
import Testing

@testable import KanoNavi

/// The web addresses written in a post open, and nothing else does.
struct WebAddressLinksTests {
    @Test(arguments: [
        ("Live at https://example.com/live/a1_B-2 soon", ["https://example.com/live/a1_B-2"]),
        (
            "https://example.com/a\nhttp://example.org/b?x=1&y=2#top",
            [
                "https://example.com/a", "http://example.org/b?x=1&y=2#top",
            ]
        ),
        // Text without a space after the address.
        ("配信はhttps://example.com/liveです", ["https://example.com/live"]),
        ("（https://example.com/live）", ["https://example.com/live"]),
        // Punctuation around the address.
        ("See https://example.com/a.", ["https://example.com/a"]),
        ("(https://example.com/a), next", ["https://example.com/a"]),
        ("https://example.com/a_(b)", ["https://example.com/a_(b)"]),
        ("HTTPS://example.com/A", ["HTTPS://example.com/A"]),
    ])
    func webAddressesAreLinks(text: String, expected: [String]) {
        let linked = WebAddressLinks.linked(text)

        #expect(String(linked.characters) == text)
        #expect(links(in: linked) == expected)
    }

    @Test(arguments: [
        "No address here", "example.com", "kanonavi://schedule", "mailto:someone@example.com", "https://",
        "@handle #tag", "",
    ])
    func anythingElseStaysText(text: String) {
        let linked = WebAddressLinks.linked(text)

        #expect(String(linked.characters) == text)
        #expect(links(in: linked).isEmpty)
    }

    private func links(in text: AttributedString) -> [String] {
        text.runs.compactMap { $0.link?.absoluteString }
    }
}
