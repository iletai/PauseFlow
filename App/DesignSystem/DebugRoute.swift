#if DEBUG
import BaseNavigationStack
import SwiftData
import SwiftUI

/// UI-gallery/debug hooks: `-debugRoute <pause|paywall|settings|rule|ruleNew>` presents a screen right after launch;
/// `-debugResetRules YES` deletes all rules, `-debugSeedRule YES` inserts one demo rule when none exists. Compiled out of Release builds.
enum DebugRoute {
    @MainActor
    static func apply(to router: AppRouter, context: ModelContext) {
        let defaults = UserDefaults.standard
        let repository = RuleRepository(context: context)
        if defaults.bool(forKey: "debugResetRules") {
            (try? repository.allRules())?.forEach { try? repository.delete($0) }
        }
        if defaults.bool(forKey: "debugSeedRule"), (try? repository.allRules().isEmpty) ?? false {
            _ = try? repository.add(RuleDraft())
        }
        let ruleID = (try? repository.allRules().first?.id) ?? nil
        switch defaults.string(forKey: "debugRoute") {
        case "pause": if let ruleID { router.present(cover: .pauseSession(ruleID)) }
        case "paywall": router.present(sheet: .paywall)
        case "settings": router.present(sheet: .settings)
        case "rule": if let ruleID { router.present(sheet: .ruleEditor(ruleID)) }
        case "ruleNew": router.present(sheet: .ruleEditor(nil))
        default: break
        }
    }
}
#endif
