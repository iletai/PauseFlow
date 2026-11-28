import Foundation
import Testing
@testable import PauseFlow

struct ShieldPolicyTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }

    private func at(_ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: hour)) ?? .now
    }

    @Test func bedtimeRunsFromTenPMToSixAM() {
        #expect(ShieldPolicy.isBedtime(at: at(22), calendar: calendar))
        #expect(ShieldPolicy.isBedtime(at: at(3), calendar: calendar))
        #expect(!ShieldPolicy.isBedtime(at: at(6), calendar: calendar))
        #expect(!ShieldPolicy.isBedtime(at: at(21), calendar: calendar))
    }

    @Test func strictIsAlwaysOrInsideBedtime() {
        #expect(ShieldPolicy.isStrict(strict: true, bedtime: false, at: at(12), calendar: calendar))
        #expect(ShieldPolicy.isStrict(strict: false, bedtime: true, at: at(23), calendar: calendar))
        #expect(!ShieldPolicy.isStrict(strict: false, bedtime: true, at: at(12), calendar: calendar))
        #expect(!ShieldPolicy.isStrict(strict: false, bedtime: false, at: at(23), calendar: calendar))
    }
}

struct ShieldPlanStoreTests {
    private func makeStore() -> ShieldPlanStore {
        let suite = "pf.tests." + UUID().uuidString
        return ShieldPlanStore(defaults: UserDefaults(suiteName: suite) ?? .standard)
    }

    private func plan(_ id: UUID = UUID(), active: Bool = true) -> PlannedRule {
        PlannedRule(id: id, selectionData: Data(), pauseSeconds: 10, intentionPrompt: true, breakMinutes: 3, strict: false, bedtime: false, isActive: active)
    }

    @Test func plansRoundTrip() {
        let store = makeStore()
        let rule = plan()
        store.save([rule])
        #expect(store.rules == [rule])
        #expect(store.rule(id: rule.id) == rule)
    }

    @Test func saveReportsRulesThatNoLongerShield() {
        let store = makeStore()
        let kept = plan()
        let removed = plan()
        let paused = plan()
        store.save([kept, removed, paused])
        let cleared = store.save([kept, plan(paused.id, active: false)])
        #expect(Set(cleared) == [removed.id, paused.id])
    }

    @Test func breakLifecycle() {
        let store = makeStore()
        let id = UUID()
        let now = Date(timeIntervalSince1970: 5_000)
        store.startBreak(ruleID: id, endsAt: now.addingTimeInterval(180))
        #expect(store.isOnBreak(ruleID: id, at: now))
        #expect(store.expiredBreakIDs(at: now).isEmpty)
        #expect(store.expiredBreakIDs(at: now.addingTimeInterval(181)) == [id])
        store.finishBreak(ruleID: id)
        #expect(!store.isOnBreak(ruleID: id, at: now))
    }

    @Test func pendingPauseHandOff() {
        let store = makeStore()
        let id = UUID()
        store.pendingPauseRuleID = id
        #expect(store.pendingPauseRuleID == id)
        store.pendingPauseRuleID = nil
        #expect(store.pendingPauseRuleID == nil)
    }

    @Test func corruptPlanDegradesToEmpty() {
        let store = makeStore()
        store.defaults.set(Data("garbage".utf8), forKey: ShieldPlanStore.rulesKey)
        #expect(store.rules.isEmpty)
    }
}

struct PauseRequestTests {
    @Test func parsesTheNotificationPayload() {
        let id = UUID()
        #expect(PauseRequest.ruleID(from: PauseRequest.userInfo(for: id)) == id)
    }

    @Test func rejectsMissingOrMalformedPayload() {
        #expect(PauseRequest.ruleID(from: [:]) == nil)
        #expect(PauseRequest.ruleID(from: [PauseRequest.userInfoKey: "nope"]) == nil)
        #expect(PauseRequest.ruleID(from: [PauseRequest.userInfoKey: 42]) == nil)
    }
}

struct PauseStatsTests {
    private func makeStats() -> PauseStats {
        PauseStats(defaults: UserDefaults(suiteName: "pf.tests." + UUID().uuidString) ?? .standard)
    }

    @Test func countsPausesAndEstimatesSavedTime() {
        let stats = makeStats()
        let now = Date(timeIntervalSince1970: 1_000_000)
        stats.record(skipped: true, now: now)
        stats.record(skipped: true, now: now)
        stats.record(skipped: false, now: now)
        #expect(stats.pausedToday(now: now) == 3)
        #expect(stats.savedToday(now: now) == .seconds(2 * PauseStats.estimatedMinutesPerSkippedOpen * 60))
    }

    @Test func resetsOnANewDay() {
        let stats = makeStats()
        let day = Date(timeIntervalSince1970: 1_000_000)
        stats.record(skipped: true, now: day)
        let nextDay = day.addingTimeInterval(86_400 * 2)
        #expect(stats.pausedToday(now: nextDay) == 0)
        stats.record(skipped: false, now: nextDay)
        #expect(stats.pausedToday(now: nextDay) == 1)
        #expect(stats.savedToday(now: nextDay) == .zero)
    }
}

@MainActor
struct PauseSessionModelTests {
    @Test func countsDownToZeroAndStops() {
        let model = PauseSessionModel(pauseSeconds: 2, requiresReason: false, isLocked: false)
        model.tick()
        #expect(model.remaining == 1)
        model.tick()
        model.tick()
        #expect(model.remaining == 0)
    }

    @Test func continueNeedsCountdownAndReason() {
        let model = PauseSessionModel(pauseSeconds: 1, requiresReason: true, isLocked: false)
        #expect(!model.canContinue)
        model.tick()
        #expect(!model.canContinue)  // still needs an intention
        model.reason = .bored
        #expect(model.canContinue)
    }

    @Test func intentionIsOptionalWhenTheRuleSkipsIt() {
        let model = PauseSessionModel(pauseSeconds: 1, requiresReason: false, isLocked: false)
        model.tick()
        #expect(model.canContinue)
    }

    @Test func strictModeNeverAllowsContinue() {
        let model = PauseSessionModel(pauseSeconds: 1, requiresReason: false, isLocked: true)
        model.tick()
        model.reason = .reply
        #expect(!model.canContinue)
    }
}
