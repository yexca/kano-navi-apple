import Foundation

extension PostArchivePage: APIResponse {
    public func resolvingMedia(against baseURL: URL) -> PostArchivePage {
        var value = self
        value.items = value.items.map { item in
            switch item {
            case .post(let post): .post(post.resolvingMedia(against: baseURL))
            case .repost(let repost): .repost(repost.resolvingMedia(against: baseURL))
            }
        }
        value.accountAvatars = resolveKanoAccountAvatars(value.accountAvatars, against: baseURL)
        return value
    }
}
