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

    /// Completion-handler form on purpose: with the `async` form the system's completion runs on a background
    /// thread, and UIKit then aborts the app (TestFlight crash, 28 Nov 2026).
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        open(ruleID: PauseRequest.ruleID(from: response.notification.request.content.userInfo), then: completionHandler)
    }

    /// Presents the rule's Pause Session, then calls `completion` once, always on the main thread.
    nonisolated func open(ruleID: UUID?, store: ShieldPlanStore = ShieldPlanStore(), then completion: @escaping () -> Void) {
        // Called exactly once, on the main actor, so handing it across the @Sendable boundary is safe.
        nonisolated(unsafe) let finish = completion
        nonisolated(unsafe) let store = store
        Task { @MainActor in
            if let ruleID {
                store.pendingPauseRuleID = nil
                requestedRuleID = ruleID
            }
            finish()
        }
    }
}
