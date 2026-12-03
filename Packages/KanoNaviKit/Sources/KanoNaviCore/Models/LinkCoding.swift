import Foundation

/// How the API models decode a link the service may leave out.
///
/// The contract writes an optional link as a string or `null`, and the web
/// board treats an empty one as no link. A string the app cannot use as an
/// address therefore decodes as absent, so one bad link costs only that link
/// and never the record or response around it. See
/// `docs/architecture/api-and-caching.md`.
///
/// These overloads are more specific than the generic methods of
/// `KeyedDecodingContainer`, so every `URL?` property and every
/// `accountAvatars` map in this module decodes through them, synthesized
/// `Codable` conformances included. A required link (a `URL` property, a
/// non-null string in the contract) still fails its response.
extension KeyedDecodingContainer {
    func decodeIfPresent(_: URL.Type, forKey key: Key) throws -> URL? {
        try decodeIfPresent(String.self, forKey: key).flatMap(URL.init(link:))
    }

    /// An `accountAvatars` map: `null` is an avatar the operator hid and
    /// stays `nil`; an address the app cannot use drops its entry, as an
    /// account without a cached avatar has none.
    func decode(_: [String: URL?].Type, forKey key: Key) throws -> [String: URL?] {
        try decode([String: String?].self, forKey: key).reduce(into: [:]) { avatars, entry in
            guard let value = entry.value else {
                avatars.updateValue(nil, forKey: entry.key)
                return
            }
            if let url = URL(link: value) {
                avatars.updateValue(url, forKey: entry.key)
            }
        }
    }
}

extension URL {
    /// The address a link from the service names, or `nil` when it names
    /// none: blank, not a URL, or a web address without a host. A relative
    /// address, such as a root-relative media path, is kept.
    init?(link value: String) {
        guard value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false,
            let url = URL(string: value)
        else { return nil }
        if let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
            url.host?.isEmpty ?? true
        {
            return nil
        }
        self = url
    }
}
