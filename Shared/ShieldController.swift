import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

/// Applies and removes shields. One named ManagedSettingsStore per rule, so rules never overwrite each other.
/// Used by the app and by the DeviceActivityMonitor extension.
enum ShieldController {
    nonisolated static func store(for ruleID: UUID) -> ManagedSettingsStore {
        ManagedSettingsStore(named: ManagedSettingsStore.Name(ruleID.uuidString))
    }

    nonisolated static func apply(_ rule: PlannedRule) {
        let selection = rule.selection
        let store = store(for: rule.id)
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
    }

    nonisolated static func clear(ruleID: UUID) {
        store(for: ruleID).clearAllSettings()
    }

    /// Persists the plan and brings every store in line with it. Rules on a break stay unshielded.
    nonisolated static func sync(_ rules: [PlannedRule], planStore: ShieldPlanStore = ShieldPlanStore(), now: Date = .now) {
        for id in planStore.save(rules) {
            clear(ruleID: id)
            planStore.finishBreak(ruleID: id)
            DeviceActivityCenter().stopMonitoring([breakActivity(for: id)])
        }
        for rule in rules where rule.isActive && !planStore.isOnBreak(ruleID: rule.id, at: now) {
            apply(rule)
        }
    }

    /// Break over: shield the apps again.
    nonisolated static func endBreak(ruleID: UUID, planStore: ShieldPlanStore = ShieldPlanStore()) {
        planStore.finishBreak(ruleID: ruleID)
        if let rule = planStore.rule(id: ruleID), rule.isActive {
            apply(rule)
        }
    }

    nonisolated static func endExpiredBreaks(planStore: ShieldPlanStore = ShieldPlanStore(), now: Date = .now) {
        for id in planStore.expiredBreakIDs(at: now) {
            endBreak(ruleID: id, planStore: planStore)
        }
    }

    // MARK: Break monitoring

    nonisolated static let breakActivityPrefix = "break-"

    nonisolated static func breakActivity(for ruleID: UUID) -> DeviceActivityName {
        DeviceActivityName(breakActivityPrefix + ruleID.uuidString)
    }

    nonisolated static func ruleID(from activity: DeviceActivityName) -> UUID? {
        guard activity.rawValue.hasPrefix(breakActivityPrefix) else { return nil }
        return UUID(uuidString: String(activity.rawValue.dropFirst(breakActivityPrefix.count)))
    }
}
