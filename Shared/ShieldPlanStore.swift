import Foundation

/// Plan + break bookkeeping in the App Group defaults. Pure data, no ManagedSettings, so it is unit-testable.
struct ShieldPlanStore {
    nonisolated static let rulesKey = "pf.plan.rules"
    nonisolated static let breaksKey = "pf.plan.breaks"
    nonisolated static let pendingKey = "pf.plan.pendingPause"

    let defaults: UserDefaults

    nonisolated init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    nonisolated var rules: [PlannedRule] {
        guard let data = defaults.data(forKey: Self.rulesKey) else { return [] }
        return (try? JSONDecoder().decode([PlannedRule].self, from: data)) ?? []
    }

    nonisolated func rule(id: UUID) -> PlannedRule? {
        rules.first { $0.id == id }
    }

    /// Returns the ids that were in the previous plan but are gone or inactive now (their shields must be cleared).
    @discardableResult
    nonisolated func save(_ newRules: [PlannedRule]) -> [UUID] {
        let previous = Set(rules.filter(\.isActive).map(\.id))
        let current = Set(newRules.filter(\.isActive).map(\.id))
        defaults.set(try? JSONEncoder().encode(newRules), forKey: Self.rulesKey)
        return Array(previous.subtracting(current))
    }

    // MARK: Breaks

    nonisolated var breakEnds: [UUID: Date] {
        let raw = defaults.dictionary(forKey: Self.breaksKey) as? [String: Date] ?? [:]
        return Dictionary(uniqueKeysWithValues: raw.compactMap { key, value in UUID(uuidString: key).map { ($0, value) } })
    }

    nonisolated func startBreak(ruleID: UUID, endsAt: Date) {
        var raw = defaults.dictionary(forKey: Self.breaksKey) as? [String: Date] ?? [:]
        raw[ruleID.uuidString] = endsAt
        defaults.set(raw, forKey: Self.breaksKey)
    }

    nonisolated func finishBreak(ruleID: UUID) {
        var raw = defaults.dictionary(forKey: Self.breaksKey) as? [String: Date] ?? [:]
        raw[ruleID.uuidString] = nil
        defaults.set(raw, forKey: Self.breaksKey)
    }

    nonisolated func isOnBreak(ruleID: UUID, at now: Date = .now) -> Bool {
        (breakEnds[ruleID] ?? .distantPast) > now
    }

    /// Rules whose break ended (shield must come back).
    nonisolated func expiredBreakIDs(at now: Date = .now) -> [UUID] {
        breakEnds.filter { $0.value <= now }.map(\.key)
    }

    // MARK: Shield -> app hand-off

    nonisolated var pendingPauseRuleID: UUID? {
        get { defaults.string(forKey: Self.pendingKey).flatMap(UUID.init(uuidString:)) }
        nonmutating set { defaults.set(newValue?.uuidString, forKey: Self.pendingKey) }
    }
}
