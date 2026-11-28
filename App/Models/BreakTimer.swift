import Foundation

/// A break after a completed pause: the blocked apps stay open until `endsAt`.
struct BreakTimer: Equatable, Sendable {
    let startedAt: Date
    let duration: TimeInterval

    init(startedAt: Date = .now, minutes: Int) {
        self.startedAt = startedAt
        self.duration = TimeInterval(minutes * 60)
    }

    var endsAt: Date { startedAt.addingTimeInterval(duration) }

    func remaining(at now: Date = .now) -> TimeInterval { max(0, endsAt.timeIntervalSince(now)) }

    func isExpired(at now: Date = .now) -> Bool { now >= endsAt }
}

/// DeviceActivity schedules must be at least 15 minutes long, so a 2-5 minute break is expressed as a 15 minute
/// window whose `warningTime` makes `intervalWillEndWarning` fire when the break is over.
struct BreakSchedule: Equatable {
    static let minimumInterval: TimeInterval = 15 * 60

    let start: DateComponents
    let end: DateComponents
    let warning: DateComponents

    init(timer: BreakTimer, calendar: Calendar = .current) {
        let windowStart = calendar.dateInterval(of: .minute, for: timer.startedAt)?.start ?? timer.startedAt
        let windowEnd = windowStart.addingTimeInterval(Self.minimumInterval)
        // Round down so the callback never fires before the break is over (up to 59 s late instead).
        let warningMinutes = max(0, Int(windowEnd.timeIntervalSince(timer.endsAt) / 60))
        start = calendar.dateComponents([.hour, .minute], from: windowStart)
        end = calendar.dateComponents([.hour, .minute], from: windowEnd)
        warning = DateComponents(minute: warningMinutes)
    }
}
