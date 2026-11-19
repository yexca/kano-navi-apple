/// `UserDefaults` keys for the app's settings, read with `@AppStorage`,
/// `NotificationPreferencesStore`, or `ServerListStore`.
nonisolated enum AppSettings {
    /// The content language, a `ContentLanguage` raw value; `system` by default.
    static let contentLanguageKey = "contentLanguage"
    /// JSON-encoded `NotificationPreferences`.
    static let notificationPreferencesKey = "notificationPreferences"
    /// The Schedule tab's mode, a `ScheduleMode` raw value; `list` by default.
    static let scheduleModeKey = "scheduleMode"
    /// The Schedule tab's mode in the wide layout of a Mac window or a
    /// regular-width iPad, a `ScheduleWideMode` raw value; `month` by default.
    static let scheduleWideModeKey = "scheduleWideMode"
    /// Whether the wide layout's Month mode shows the selected day's entries
    /// in an inspector; `true` by default.
    static let scheduleInspectorKey = "scheduleInspector"
    /// The selected server's `ServiceServer` ID; the default built-in server
    /// when unset.
    static let selectedServerKey = "selectedServer"
    /// JSON-encoded `[ServiceServer]`, the servers the person added.
    static let customServersKey = "customServers"
}
