import FamilyControls
import Foundation
import ManagedSettings

/// Extension-facing mirror of a rule. The app writes these to the App Group; extensions only read them,
/// so they never need to open the SwiftData store.
struct PlannedRule: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var selectionData: Data
    var pauseSeconds: Int
    var intentionPrompt: Bool
    var breakMinutes: Int
    var strict: Bool
    var bedtime: Bool
    var isActive: Bool

    nonisolated var selection: FamilyActivitySelection {
        (try? JSONDecoder().decode(FamilyActivitySelection.self, from: selectionData)) ?? FamilyActivitySelection()
    }

    nonisolated func isStrict(at date: Date = .now, calendar: Calendar = .current) -> Bool {
        ShieldPolicy.isStrict(strict: strict, bedtime: bedtime, at: date, calendar: calendar)
    }

    nonisolated func contains(application token: ApplicationToken) -> Bool {
        selection.applicationTokens.contains(token)
    }

    nonisolated func contains(category token: ActivityCategoryToken) -> Bool {
        selection.categoryTokens.contains(token)
    }

    nonisolated func contains(webDomain token: WebDomainToken) -> Bool {
        selection.webDomainTokens.contains(token)
    }
}
