import Foundation

/// Strict Mode rules shared by the app, the shield configuration and the shield actions.
enum ShieldPolicy {
    /// Bedtime window "After 10 PM": 22:00 until 06:00 local time.
    nonisolated static let bedtimeStartHour = 22
    nonisolated static let bedtimeEndHour = 6

    nonisolated static func isBedtime(at date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= bedtimeStartHour || hour < bedtimeEndHour
    }

    /// Strict = no skip button: either always (Strict Mode) or inside the bedtime window.
    nonisolated static func isStrict(strict: Bool, bedtime: Bool, at date: Date, calendar: Calendar = .current) -> Bool {
        strict || (bedtime && isBedtime(at: date, calendar: calendar))
    }
}
