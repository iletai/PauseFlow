import Foundation
import Synchronization
import Testing
@testable import PauseFlow

@MainActor
struct BreakCoordinatorTests {
    private struct MonitorError: Error {}

    private func makeStore() -> ShieldPlanStore {
        ShieldPlanStore(defaults: UserDefaults(suiteName: "pf.tests." + UUID().uuidString) ?? .standard)
    }

    private func plan() -> PlannedRule {
        PlannedRule(id: UUID(), selectionData: Data(), pauseSeconds: 10, intentionPrompt: true, breakMinutes: 3, strict: false, bedtime: false, isActive: true)
    }

    @Test func failedMonitoringKeepsTheShieldAndRecordsNoBreak() {
        let store = makeStore()
        let rule = plan()
        #expect(throws: MonitorError.self) {
            try BreakCoordinator.begin(for: rule, planStore: store, monitor: { _, _ in throw MonitorError() })
        }
        #expect(!store.isOnBreak(ruleID: rule.id))
        #expect(store.breakEnds.isEmpty)
    }

    @Test func successfulMonitoringStartsTheBreak() throws {
        let store = makeStore()
        let rule = plan()
        let now = Date(timeIntervalSince1970: 2_000_000)
        let scheduled = Mutex<String?>(nil)
        try BreakCoordinator.begin(for: rule, now: now, planStore: store, monitor: { name, _ in scheduled.withLock { $0 = name.rawValue } })
        #expect(scheduled.withLock { $0 } == ShieldController.breakActivity(for: rule.id).rawValue)
        #expect(store.breakEnds[rule.id] == now.addingTimeInterval(180))
    }
}
