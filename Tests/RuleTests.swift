import FamilyControls
import Foundation
import SwiftData
import Testing
@testable import PauseFlow

struct RuleTests {
    @Test func newRuleUsesSpecDefaults() {
        let rule = Rule()
        #expect(rule.pauseSeconds == 10)
        #expect(rule.breakMinutes == 3)
        #expect(rule.intentionPrompt)
        #expect(!rule.strict)
        #expect(!rule.bedtime)
        #expect(rule.isActive)
        #expect(rule.itemCount == 0)
    }

    @Test func plannedMirrorsTheRule() {
        let rule = Rule(pauseSeconds: 15, intentionPrompt: false, breakMinutes: 5, strict: true, bedtime: true)
        let plan = rule.planned
        #expect(plan.id == rule.id)
        #expect(plan.pauseSeconds == 15)
        #expect(plan.breakMinutes == 5)
        #expect(!plan.intentionPrompt)
        #expect(plan.strict && plan.bedtime && plan.isActive)
        #expect(plan.selectionData == rule.selectionData)
    }

    @Test func selectionSurvivesEncodeDecode() {
        let rule = Rule()
        rule.selection = FamilyActivitySelection()
        #expect(rule.selection.itemCount == 0)
        rule.selectionData = Data("not json".utf8)
        #expect(rule.selection.itemCount == 0)  // corrupt data degrades to an empty selection
    }

    @Test func draftNeedsAtLeastOneApp() {
        var draft = RuleDraft()
        #expect(!draft.canSave)
        draft.pauseSeconds = 15
        draft.strict = true
        let rule = Rule()
        draft.apply(to: rule)
        #expect(rule.pauseSeconds == 15)
        #expect(rule.strict)
        #expect(RuleDraft(rule).pauseSeconds == 15)
        #expect(draft.makeRule().breakMinutes == RuleOptions.defaultBreakMinutes)
    }

    @Test func ruleIsPersistedAndFetchedInMemory() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let first = Rule(breakMinutes: 2)
        context.insert(first)
        context.insert(Rule(breakMinutes: 5, createdAt: .now.addingTimeInterval(10)))
        try context.save()
        let fetched = try context.fetch(FetchDescriptor<Rule>(sortBy: [SortDescriptor(\.createdAt)]))
        #expect(fetched.count == 2)
        #expect(fetched.first?.id == first.id)
        #expect(fetched.first?.breakMinutes == 2)
    }

    @Test func optionsMatchTheSpec() {
        #expect(RuleOptions.pauseSeconds == [10, 15])
        #expect(RuleOptions.breakMinutes == [2, 3, 5])
    }
}

struct PlanGateTests {
    @Test func freePlanAllowsOneActiveRule() {
        #expect(PlanGate.canActivateRule(activeRuleCount: 0, isPro: false))
        #expect(!PlanGate.canActivateRule(activeRuleCount: 1, isPro: false))
        #expect(!PlanGate.canActivateRule(activeRuleCount: 3, isPro: false))
    }

    @Test func proIsUnlimited() {
        #expect(PlanGate.canActivateRule(activeRuleCount: 10, isPro: true))
    }

    @Test func strictModeNeedsPro() {
        #expect(!PlanGate.canUseStrict(isPro: false))
        #expect(PlanGate.canUseStrict(isPro: true))
    }
}
