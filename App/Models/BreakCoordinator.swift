import DeviceActivity
import Foundation

/// Starts a break: asks DeviceActivity to bring the shield back when the break ends, then lifts the rule's shield.
/// Fail-closed: if monitoring cannot start, nothing is lifted and the error is thrown to the caller.
enum BreakCoordinator {
    typealias MonitorStarter = @Sendable (DeviceActivityName, DeviceActivitySchedule) throws -> Void

    /// Production starter. Injected in tests.
    static let systemMonitor: MonitorStarter = { name, schedule in
        try DeviceActivityCenter().startMonitoring(name, during: schedule)
    }

    @MainActor
    static func begin(
        for rule: PlannedRule,
        now: Date = .now,
        planStore: ShieldPlanStore = ShieldPlanStore(),
        monitor: MonitorStarter = systemMonitor
    ) throws {
        let timer = BreakTimer(startedAt: now, minutes: rule.breakMinutes)
        let plan = BreakSchedule(timer: timer)
        let schedule = DeviceActivitySchedule(
            intervalStart: plan.start, intervalEnd: plan.end, repeats: false, warningTime: plan.warning
        )
        // Monitoring first: only when the re-shield is guaranteed to be scheduled may the shield come off.
        try monitor(ShieldController.breakActivity(for: rule.id), schedule)
        planStore.startBreak(ruleID: rule.id, endsAt: timer.endsAt)
        ShieldController.clear(ruleID: rule.id)
    }
}
