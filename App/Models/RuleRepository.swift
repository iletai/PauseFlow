import Foundation
import SwiftData

/// Rule CRUD. Every change re-syncs the App Group plan and the ManagedSettings shields.
@MainActor
struct RuleRepository {
    let context: ModelContext

    func allRules() throws -> [Rule] {
        try context.fetch(FetchDescriptor<Rule>(sortBy: [SortDescriptor(\.createdAt)]))
    }

    func rule(id: UUID) -> Rule? {
        var descriptor = FetchDescriptor<Rule>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    @discardableResult
    func add(_ draft: RuleDraft) throws -> Rule {
        let rule = draft.makeRule()
        context.insert(rule)
        try save()
        return rule
    }

    func update(_ rule: Rule, with draft: RuleDraft) throws {
        draft.apply(to: rule)
        try save()
    }

    func setStrict(_ strict: Bool, for rules: [Rule]) throws {
        rules.forEach { $0.strict = strict }
        try save()
    }

    func delete(_ rule: Rule) throws {
        context.delete(rule)
        try save()
    }

    /// Writes the plan for the extensions and (re)applies shields. Also used after launch.
    func syncShields() throws {
        ShieldController.sync(try allRules().map(\.planned))
    }

    private func save() throws {
        try context.save()
        try syncShields()
    }
}
