import Foundation

/// The one gate for addresses the API hands the app to open outside it:
/// provenance pages, watch pages, store pages and posts.
///
/// Only an `http` or `https` address with a host passes. A server, and
/// above all one a person adds, could otherwise hand over `tel:`, the app's
/// own `kanonavi:` routes or another app's scheme, which a tap would open.
/// Addresses the app writes itself (settings, mail, calendar subscriptions)
/// do not pass through here.
nonisolated enum OutsideURL {
    /// `url` when it is a web page to open outside the app, else `nil`.
    static func web(_ url: URL?) -> URL? {
        guard let url, let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
            url.host()?.isEmpty == false
        else { return nil }
        return url
    }
}
