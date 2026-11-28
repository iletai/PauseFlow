import Foundation

/// Home hero numbers. "Saved" is an estimate: every pause the user closed instead of continuing counts as
/// `estimatedMinutesPerSkippedOpen` minutes not spent in the app (shown with "~").
struct PauseStats {
    static let estimatedMinutesPerSkippedOpen = 5

    private static let dayKey = "pf.stats.day"
    private static let pausedKey = "pf.stats.paused"
    private static let skippedKey = "pf.stats.skipped"

    let defaults: UserDefaults
    var calendar: Calendar = .current

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current) {
        self.defaults = defaults
        self.calendar = calendar
    }

    func pausedToday(now: Date = .now) -> Int {
        rolledOver(now: now) ? 0 : defaults.integer(forKey: Self.pausedKey)
    }

    func savedToday(now: Date = .now) -> Duration {
        let skipped = rolledOver(now: now) ? 0 : defaults.integer(forKey: Self.skippedKey)
        return .seconds(skipped * Self.estimatedMinutesPerSkippedOpen * 60)
    }

    /// A pause session was shown; `skipped` = the user closed it without continuing.
    func record(skipped: Bool, now: Date = .now) {
        if rolledOver(now: now) {
            defaults.set(dayStamp(now), forKey: Self.dayKey)
            defaults.set(0, forKey: Self.pausedKey)
            defaults.set(0, forKey: Self.skippedKey)
        }
        defaults.set(defaults.integer(forKey: Self.pausedKey) + 1, forKey: Self.pausedKey)
        if skipped {
            defaults.set(defaults.integer(forKey: Self.skippedKey) + 1, forKey: Self.skippedKey)
        }
    }

    private func rolledOver(now: Date) -> Bool {
        defaults.string(forKey: Self.dayKey) != dayStamp(now)
    }

    private func dayStamp(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}
