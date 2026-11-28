import Foundation

/// App Group shared by the app and its Screen Time extensions. The id comes from `APP_GROUP_ID`
/// in each target's Info.plist (fed by Config/Shared.xcconfig), never hardcoded.
enum AppGroup {
    nonisolated static var id: String {
        Bundle.main.object(forInfoDictionaryKey: "APP_GROUP_ID") as? String ?? ""
    }

    /// Falls back to the standard suite when the group is unavailable (unsigned simulator builds, tests).
    nonisolated static var defaults: UserDefaults {
        UserDefaults(suiteName: id) ?? .standard
    }

    nonisolated static var containerURL: URL? {
        id.isEmpty ? nil : FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }
}
