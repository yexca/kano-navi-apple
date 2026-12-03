import XCTest

extension XCUIApplication {
    /// The app as every UI test launches it: in `language` and `locale`,
    /// reading recorded fixtures from a server at
    /// `example.invalid` with an empty cache and no saved settings.
    ///
    /// The Debug app reads the launch environment set here (`TestLaunch` in
    /// the app); a launch without it would read the configured server.
    @MainActor
    static func kanoNavi(language: String = "en", locale: String = "en_US") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["KANO_NAVI_TEST_LAUNCH"] = "ui-test"
        app.launchArguments += ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        return app
    }
}
