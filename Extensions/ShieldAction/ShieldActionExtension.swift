import FamilyControls
import ManagedSettings
import UserNotifications

/// Shield buttons. Primary closes the blocked app. Secondary ("Pause First") cannot open PauseFlow from
/// an extension, so it posts a local notification; tapping it opens the pause flow [unverified on device].
final class ShieldActionExtension: ShieldActionDelegate {
    override func handle(action: ShieldAction, for application: ApplicationToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, rule: planStore.rules.first { $0.contains(application: application) }, completionHandler)
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, rule: planStore.rules.first { $0.contains(webDomain: webDomain) }, completionHandler)
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, rule: planStore.rules.first { $0.contains(category: category) }, completionHandler)
    }

    private var planStore: ShieldPlanStore { ShieldPlanStore() }

    private func respond(to action: ShieldAction, rule: PlannedRule?, _ completionHandler: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case .primaryButtonPressed:
            completionHandler(.close)
        case .secondaryButtonPressed:
            // Strict rules render no secondary button; ignore a stray tap defensively.
            guard let rule, !rule.isStrict() else {
                completionHandler(.close)
                return
            }
            planStore.pendingPauseRuleID = rule.id
            postPauseNotification(ruleID: rule.id) { completionHandler(.close) }
        default:
            // Submenu actions (newer SDKs) are not offered by the shield configuration.
            completionHandler(.none)
        }
    }

    private func postPauseNotification(ruleID: UUID, completion: @escaping () -> Void) {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "shield.title")
        content.body = String(localized: "shield.subtitle")
        content.userInfo = PauseRequest.userInfo(for: ruleID)
        content.interruptionLevel = .timeSensitive
        let request = UNNotificationRequest(identifier: "pause-\(ruleID.uuidString)", content: content, trigger: nil)
        // The system calls this completion exactly once, so handing it across the @Sendable boundary is safe.
        nonisolated(unsafe) let finish = completion
        UNUserNotificationCenter.current().add(request) { _ in finish() }
    }
}
