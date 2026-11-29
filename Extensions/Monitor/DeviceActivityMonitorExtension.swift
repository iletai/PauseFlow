import DeviceActivity

/// Re-applies a rule's shield when its break ends.
/// A DeviceActivity schedule must span >= 15 min, so the app starts a 15 min schedule and sets
/// `warningTime` so `intervalWillEndWarning` fires when the break (2-5 min) is over; `intervalDidEnd` is the backstop.
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        reshield(activity)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        reshield(activity)
    }

    private func reshield(_ activity: DeviceActivityName) {
        guard let ruleID = ShieldController.ruleID(from: activity) else { return }
        ShieldController.endBreak(ruleID: ruleID)
    }
}
