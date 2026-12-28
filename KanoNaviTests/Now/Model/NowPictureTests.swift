import Foundation
import Testing

@testable import KanoNavi

@MainActor
struct NowPictureTests {
    @Test func profileViewerPagesFromTheBannerToTheAvatar() throws {
        var profile = NowProfile(dashboard: try DashboardFixture().dashboard())
        profile.bannerURL = URL(string: "https://example.com/media/profile/banner")
        profile.avatarURL = URL(string: "https://example.com/media/profile/avatar")

        let pictures = NowPicture.profile(profile)

        #expect(pictures.map(\.role) == [.banner, .avatar])
        #expect(pictures.map(\.url.lastPathComponent) == ["banner", "avatar"])
    }

    @Test func profileViewerLeavesOutAMissingImage() throws {
        var profile = NowProfile(dashboard: try DashboardFixture().dashboard())
        profile.bannerURL = nil
        profile.avatarURL = URL(string: "https://example.com/media/profile/avatar")

        #expect(NowPicture.profile(profile).map(\.role) == [.avatar])
    }

    @Test func aCoverIsViewedAloneAndAProfilePictureWithTheOther() throws {
        var profile = NowProfile(dashboard: try DashboardFixture().dashboard())
        profile.bannerURL = URL(string: "https://example.com/media/profile/banner")
        let avatarURL = try #require(URL(string: "https://example.com/media/profile/avatar"))
        profile.avatarURL = avatarURL
        let cover = NowPicture(role: .cover, url: try #require(URL(string: "https://example.com/thumb/v")))

        #expect(NowPicture.viewed(from: cover, profile: profile) == [cover])
        #expect(
            NowPicture.viewed(from: NowPicture(role: .avatar, url: avatarURL), profile: profile)
                == NowPicture.profile(profile))
    }
}
