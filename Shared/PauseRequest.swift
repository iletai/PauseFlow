import Foundation

/// The Shield "Pause First" button cannot open the app, so the extension posts a local notification
/// whose userInfo carries the rule id; tapping it opens the pause flow.
enum PauseRequest {
    nonisolated static let userInfoKey = "pf.pauseRuleID"

    nonisolated static func userInfo(for ruleID: UUID) -> [String: String] {
        [userInfoKey: ruleID.uuidString]
    }

    nonisolated static func ruleID(from userInfo: [AnyHashable: Any]) -> UUID? {
        (userInfo[userInfoKey] as? String).flatMap(UUID.init(uuidString:))
    }
}
