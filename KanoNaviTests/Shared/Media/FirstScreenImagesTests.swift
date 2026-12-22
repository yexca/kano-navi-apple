import Foundation
import Observation
import SwiftUI
import Synchronization
import Testing

@testable import KanoNavi

private typealias F = MediaImageFixtures

/// The images a list opens on are decoded at once from the disk cache; one
/// that scrolls into view goes through the loader, which reads and decodes
/// away from the main actor.
@MainActor
struct FirstScreenImagesTests {
    @Observable
    final class Feed {
        let first: URL
        let last: URL
        var position = ScrollPosition(edge: .top)
        /// What the list's images read from the environment.
        var decodesAtOnce: Bool?

        init(first: URL, last: URL) {
            self.first = first
            self.last = last
        }
    }

    struct SwitchReader: View {
        let feed: Feed
        @Environment(\.mediaImageDecodesCachedFilesAtOnce) private var decodesAtOnce

        var body: some View {
            Color.clear.onChange(of: decodesAtOnce, initial: true) { _, decodesAtOnce in
                feed.decodesAtOnce = decodesAtOnce
            }
        }
    }

    struct FeedView: View {
        @Bindable var feed: Feed

        var body: some View {
            ScrollView {
                LazyVStack(spacing: 0) {
                    picture(feed.first)
                    // Enough rows that the last picture is not made ahead of
                    // time.
                    ForEach(0..<20, id: \.self) { _ in
                        Color.clear.frame(height: 300)
                    }
                    picture(feed.last)
                }
            }
            .scrollPosition($feed.position)
            .background { SwitchReader(feed: feed) }
            .decodesFirstScreenImagesAtOnce()
        }

        private func picture(_ url: URL) -> some View {
            MediaImage(decorative: MediaImageSource(url: url), contentMode: .fill)
                .frame(width: 50, height: 50)
        }
    }

    @Test func onlyTheImagesTheListOpensOnAreDecodedAtOnce() async throws {
        let first = F.uniqueURL()
        let last = F.uniqueURL()
        let png = F.png(width: 64, height: 64)
        let disk = URLCache(memoryCapacity: 1024 * 1024, diskCapacity: 0)
        for url in [first, last] {
            let response = try #require(
                HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
            disk.storeCachedResponse(
                CachedURLResponse(response: response, data: png), for: MediaImageDownload.request(for: url))
        }
        let fetched = Mutex<[URL]>([])
        let loader = MediaImageLoader(diskCache: disk) { url in
            fetched.withLock { $0.append(url) }
            return png
        }
        let feed = Feed(first: first, last: last)

        let hosted = try HostedView(
            FeedView(feed: feed).environment(\.mediaImageLoader, loader),
            size: CGSize(width: 300, height: 400))
        defer { hosted.close() }

        #expect(await Eventually.wait { loader.memory.largestImage(of: first) != nil })
        #expect(fetched.withLock { $0 }.isEmpty)
        #expect(loader.memory.largestImage(of: last) == nil)
        #expect(feed.decodesAtOnce == true)

        // A finger moves the list a little before anything new comes on
        // screen.
        feed.position.scrollTo(y: 40)
        #expect(await Eventually.wait { feed.decodesAtOnce == false })
        feed.position.scrollTo(edge: .bottom)

        #expect(await Eventually.wait { loader.memory.largestImage(of: last) != nil })
        // The lazy stack may make the row twice on the way, so only which
        // picture was fetched counts.
        #expect(Set(fetched.withLock { $0 }) == [last])
    }
}
