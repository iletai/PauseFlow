import Foundation

/// The languages the app speaks. The choice is kept where iOS keeps its own per-app language, so Settings in the app
/// and Settings on the iPhone always agree; a copy in the App Group tells the shield, which runs outside of the app.
/// The app's own texts change at once; Apple's windows follow at the next start.
enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system, vi, en, es, de, ja, fr
    case pt = "pt-BR"

    static let spoken = allCases.filter { $0 != .system }
    private static let storageKey = "AppleLanguages"
    private static let sharedKey = "appLanguage"

    var id: String { rawValue }

    /// Each language in its own words.
    var name: String {
        switch self {
        case .system: AppLanguage.text("language.system")
        case .vi: "Tiếng Việt"
        case .en: "English"
        case .es: "Español"
        case .de: "Deutsch"
        case .ja: "日本語"
        case .fr: "Français"
        case .pt: "Português"
        }
    }

    /// A letter that belongs to the language, drawn in front of its name.
    var letter: String? {
        switch self {
        case .system: nil
        case .vi: "Đ"
        case .en: "A"
        case .es: "Ñ"
        case .de: "Ö"
        case .ja: "あ"
        case .fr: "Ç"
        case .pt: "Ã"
        }
    }

    // MARK: - Choice

    /// What was chosen for this app, `system` when nothing was.
    static var chosen: AppLanguage {
        if isExtension { return AppGroup.defaults.string(forKey: sharedKey).flatMap(AppLanguage.init(rawValue:)) ?? .system }
        guard let domain = Bundle.main.bundleIdentifier,
              let own = UserDefaults.standard.persistentDomain(forName: domain)?[storageKey] as? [String], !own.isEmpty else { return .system }
        return best(for: own)
    }

    static func choose(_ language: AppLanguage) {
        if language == .system {
            UserDefaults.standard.removeObject(forKey: storageKey)
        } else {
            UserDefaults.standard.set([language.rawValue], forKey: storageKey)
        }
        tellTheShield()
    }

    /// The shield and its notification read the choice from the App Group.
    static func tellTheShield() {
        let language = chosen
        AppGroup.defaults.set(language == .system ? nil : language.rawValue, forKey: sharedKey)
    }

    private static var isExtension: Bool { Bundle.main.bundleURL.pathExtension == "appex" }

    /// The language on screen, never `system`.
    static var inUse: AppLanguage { chosen == .system ? best(for: UserDefaults.standard.stringArray(forKey: storageKey) ?? Locale.preferredLanguages) : chosen }

    /// What the phone itself speaks, for the "same as iPhone" line; nil when iOS does not tell.
    static var phone: AppLanguage? {
        if chosen == .system { return inUse }
        let list = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?[storageKey]
            ?? CFPreferencesCopyValue(storageKey as CFString, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return (list as? [String]).map(best(for:))
    }

    /// First language of the list that the app speaks, English when there is none.
    static func best(for preferred: [String]) -> AppLanguage {
        for tag in preferred {
            if let code = Locale(identifier: tag).language.languageCode?.identifier, let match = spoken.first(where: { $0.rawValue.prefix(2) == code }) { return match }
        }
        return .en
    }

    /// Dates and sizes follow the phone's region when it speaks the same language.
    static var locale: Locale {
        let language = inUse
        if Locale.current.language.languageCode?.identifier == String(language.rawValue.prefix(2)) { return .current }
        return Locale(identifier: language.region)
    }

    private var region: String {
        switch self {
        case .system, .en: "en_US"
        case .vi: "vi_VN"
        case .es: "es_ES"
        case .de: "de_DE"
        case .ja: "ja_JP"
        case .fr: "fr_FR"
        case .pt: "pt_BR"
        }
    }

    // MARK: - Texts outside of SwiftUI's Text

    private static var bundle: Bundle {
        Bundle.main.path(forResource: inUse.rawValue, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
    }

    /// Like `String(localized:)`, in the language on screen.
    static func text(_ key: String.LocalizationValue) -> String {
        String(localized: key, bundle: bundle, locale: locale)
    }
}
