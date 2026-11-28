import DeviceActivity
import Foundation

/// Starts a break: lifts the rule's shield and asks DeviceActivity to bring it back when the break ends.
enum BreakCoordinator {
    @MainActor
    static func begin(for rule: PlannedRule, now: Date = .now, planStore: ShieldPlanStore = ShieldPlanStore()) {
        let timer = BreakTimer(startedAt: now, minutes: rule.breakMinutes)
        planStore.startBreak(ruleID: rule.id, endsAt: timer.endsAt)
        ShieldController.clear(ruleID: rule.id)

        let plan = BreakSchedule(timer: timer)
        let schedule = DeviceActivitySchedule(
            intervalStart: plan.start, intervalEnd: plan.end, repeats: false, warningTime: plan.warning
        )
        do {
            try DeviceActivityCenter().startMonitoring(ShieldController.breakActivity(for: rule.id), during: schedule)
        } catch {
            // shortcut: fail open. The shield returns when the app is next active (endExpiredBreaks); a
            // dedicated fallback timer is needed if monitoring proves unreliable on device [unverified].
            Log.app.error("Break monitoring failed: \(error.localizedDescription)")
        }
    }
}
