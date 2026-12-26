import Observation

/// Tells the screens that the language changed.
@MainActor
@Observable
final class LanguageSwitch {
    /// The language Apple's own windows use until the app is opened again.
    let atStart = AppLanguage.inUse
    private(set) var chosen = AppLanguage.chosen
    private(set) var inUse = AppLanguage.inUse

    func choose(_ language: AppLanguage) {
        AppLanguage.choose(language)
        chosen = language
        inUse = AppLanguage.inUse
    }

    /// The language can also be changed in the iPhone's Settings.
    func refresh() {
        if chosen != AppLanguage.chosen { chosen = AppLanguage.chosen }
        if inUse != AppLanguage.inUse { inUse = AppLanguage.inUse }
        AppLanguage.tellTheShield()
    }
}
