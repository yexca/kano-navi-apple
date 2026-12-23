/// `UserDefaults` keys for the app's settings, read with `@AppStorage`,
/// `NotificationPreferencesStore`, or `ServerListStore`.
nonisolated enum AppSettings {
    /// The content language, a `ContentLanguage` raw value; `system` by default.
    static let contentLanguageKey = "contentLanguage"
    /// JSON-encoded `NotificationPreferences`.
    static let notificationPreferencesKey = "notificationPreferences"
    /// The Schedule tab's mode, a `ScheduleMode` raw value; `list` by default.
    static let scheduleModeKey = "scheduleMode"
    /// The level the phone layout's grid rests on, a `ScheduleGridLevel` raw
    /// value; when unset or not one of the mode's levels, the mode's own
    /// level.
    static let scheduleGridLevelKey = "scheduleGridLevel"
    /// The Schedule tab's mode in the wide layout of a Mac window or a
    /// regular-width iPad, a `ScheduleWideMode` raw value; `month` by default.
    static let scheduleWideModeKey = "scheduleWideMode"
    /// The languages the LINE BLOG reader shows, a `LineBlogReadingMode` raw
    /// value; `both` by default.
    static let lineBlogReadingModeKey = "lineBlogReadingMode"
    /// The selected server's `ServiceServer` ID; the default built-in server
    /// when unset.
    static let selectedServerKey = "selectedServer"
    /// JSON-encoded `[ServiceServer]`, the servers the person added.
    static let customServersKey = "customServers"
}
