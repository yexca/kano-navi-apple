import Foundation
import Testing

@testable import KanoNavi

/// Only a web page an API record names is opened outside the app.
struct OutsideURLTests {
    @Test(arguments: [
        "https://example.com/page", "http://example.com/page?x=1#top", "HTTPS://Example.com",
    ])
    func webPageIsOpened(address: String) throws {
        let url = try #require(URL(string: address))

        #expect(OutsideURL.web(url) == url)
    }

    @Test(arguments: [
        "tel:0000", "kanonavi://schedule", "kanonavi-lineblog-article:2002", "mailto:someone@example.com",
        "javascript:alert(1)", "file:///etc/hosts", "data:text/html,x", "ftp://example.com/a",
        "https:///nohost", "/relative/path",
    ])
    func anythingElseIsNot(address: String) throws {
        let url = try #require(URL(string: address))

        #expect(OutsideURL.web(url) == nil)
    }

    @Test func noAddressIsNotOpened() {
        #expect(OutsideURL.web(nil) == nil)
    }
}
