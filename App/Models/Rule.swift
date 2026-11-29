import FamilyControls
import Foundation
import SwiftData

/// One pause rule: a set of blocked apps plus how the pause behaves. Stored in the App Group container.
@Model
final class Rule {
    @Attribute(.unique) var id: UUID
    var selectionData: Data
    var pauseSeconds: Int
    var intentionPrompt: Bool
    var breakMinutes: Int
    var strict: Bool
    var bedtime: Bool
    var isActive: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        selection: FamilyActivitySelection = FamilyActivitySelection(),
        pauseSeconds: Int = RuleOptions.defaultPauseSeconds,
        intentionPrompt: Bool = true,
        breakMinutes: Int = RuleOptions.defaultBreakMinutes,
        strict: Bool = false,
        bedtime: Bool = false,
        isActive: Bool = true,
        createdAt: Date = .now
    ) {
        self.id = id
        self.selectionData = Self.encode(selection)
        self.pauseSeconds = pauseSeconds
        self.intentionPrompt = intentionPrompt
        self.breakMinutes = breakMinutes
        self.strict = strict
        self.bedtime = bedtime
        self.isActive = isActive
        self.createdAt = createdAt
    }

    var selection: FamilyActivitySelection {
        get { (try? JSONDecoder().decode(FamilyActivitySelection.self, from: selectionData)) ?? FamilyActivitySelection() }
        set { selectionData = Self.encode(newValue) }
    }

    /// Apps + categories + web domains in the selection.
    var itemCount: Int { selection.itemCount }

    var planned: PlannedRule {
        PlannedRule(
            id: id, selectionData: selectionData, pauseSeconds: pauseSeconds, intentionPrompt: intentionPrompt,
            breakMinutes: breakMinutes, strict: strict, bedtime: bedtime, isActive: isActive
        )
    }

    func isStrict(at date: Date = .now) -> Bool {
        planned.isStrict(at: date)
    }

    private static func encode(_ selection: FamilyActivitySelection) -> Data {
        (try? JSONEncoder().encode(selection)) ?? Data()
    }
}

extension FamilyActivitySelection {
    var itemCount: Int { applicationTokens.count + categoryTokens.count + webDomainTokens.count }
}

/// Options offered by the rule editor (SPEC: pause 10s/15s, break 2m/3m/5m).
enum RuleOptions {
    static let pauseSeconds = [10, 15]
    static let breakMinutes = [2, 3, 5]
    static let defaultPauseSeconds = 10
    static let defaultBreakMinutes = 3
}

/// Editable copy of a rule: Cancel in the editor simply drops it.
struct RuleDraft: Equatable {
    var selection = FamilyActivitySelection()
    var pauseSeconds = RuleOptions.defaultPauseSeconds
    var intentionPrompt = true
    var breakMinutes = RuleOptions.defaultBreakMinutes
    var strict = false
    var bedtime = false

    init() {}

    init(_ rule: Rule) {
        selection = rule.selection
        pauseSeconds = rule.pauseSeconds
        intentionPrompt = rule.intentionPrompt
        breakMinutes = rule.breakMinutes
        strict = rule.strict
        bedtime = rule.bedtime
    }

    var canSave: Bool { selection.itemCount > 0 }

    func apply(to rule: Rule) {
        rule.selection = selection
        rule.pauseSeconds = pauseSeconds
        rule.intentionPrompt = intentionPrompt
        rule.breakMinutes = breakMinutes
        rule.strict = strict
        rule.bedtime = bedtime
    }

    func makeRule() -> Rule {
        Rule(
            selection: selection, pauseSeconds: pauseSeconds, intentionPrompt: intentionPrompt,
            breakMinutes: breakMinutes, strict: strict, bedtime: bedtime
        )
    }
}

/// Free plan = 1 active rule. Strict Mode is a paid feature (SPEC section 2, Rule Editor gating).
enum PlanGate {
    static let freeActiveRuleLimit = 1

    static func canActivateRule(activeRuleCount: Int, isPro: Bool) -> Bool {
        isPro || activeRuleCount < freeActiveRuleLimit
    }

    static func canUseStrict(isPro: Bool) -> Bool {
        isPro
    }
}
