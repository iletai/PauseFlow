import Foundation
import Observation
import UserNotifications

/// Brings the user from the Shield into the Pause Session. The Shield cannot open the app, so the
/// ShieldAction extension posts a local notification; tapping it (or opening the app afterwards) lands here.
@MainActor
@Observable
final class PauseRequestCenter: NSObject, UNUserNotificationCenterDelegate {
    /// Rule whose Pause Session should be presented next.
    var requestedRuleID: UUID?

    func install() {
        UNUserNotificationCenter.current().delegate = self
    }

    /// Asked once the first rule exists (in context); the app works without it, only the Shield hand-off needs it.
    func requestNotificationAuthorization() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    /// Picks up a hand-off the extension left in the App Group when the app becomes active.
    func consumePending(store: ShieldPlanStore = ShieldPlanStore()) {
        guard let id = store.pendingPauseRuleID else { return }
        store.pendingPauseRuleID = nil
        requestedRuleID = id
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let id = PauseRequest.ruleID(from: response.notification.request.content.userInfo) else { return }
        await MainActor.run {
            ShieldPlanStore().pendingPauseRuleID = nil
            requestedRuleID = id
        }
    }
}
