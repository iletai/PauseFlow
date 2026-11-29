import Foundation
import Testing
@testable import PauseFlow

struct BreakTimerTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    @Test func endsAfterTheConfiguredMinutes() {
        let timer = BreakTimer(startedAt: start, minutes: 3)
        #expect(timer.endsAt == start.addingTimeInterval(180))
        #expect(timer.remaining(at: start.addingTimeInterval(60)) == 120)
    }

    @Test func remainingNeverGoesNegative() {
        let timer = BreakTimer(startedAt: start, minutes: 2)
        #expect(timer.remaining(at: start.addingTimeInterval(500)) == 0)
    }

    @Test func expiresExactlyAtTheEnd() {
        let timer = BreakTimer(startedAt: start, minutes: 2)
        #expect(!timer.isExpired(at: start.addingTimeInterval(119)))
        #expect(timer.isExpired(at: start.addingTimeInterval(120)))
    }
}

struct BreakScheduleTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }

    private func date(_ hour: Int, _ minute: Int, _ second: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: hour, minute: minute, second: second)) ?? .now
    }

    @Test func spansTheMinimumFifteenMinutes() {
        let schedule = BreakSchedule(timer: BreakTimer(startedAt: date(12, 3, 30), minutes: 3), calendar: calendar)
        #expect(schedule.start.hour == 12 && schedule.start.minute == 3)
        #expect(schedule.end.hour == 12 && schedule.end.minute == 18)
    }

    @Test func warningFiresNoEarlierThanTheBreakEnd() {
        let timer = BreakTimer(startedAt: date(12, 3, 30), minutes: 3)  // ends 12:06:30
        let schedule = BreakSchedule(timer: timer, calendar: calendar)
        // 12:18 - 11 min = 12:07, after the break ends.
        #expect(schedule.warning.minute == 11)
        let fires = date(12, 18, 0).addingTimeInterval(-Double(schedule.warning.minute ?? 0) * 60)
        #expect(fires >= timer.endsAt)
        #expect(fires.timeIntervalSince(timer.endsAt) < 60)
    }

    @Test func crossesTheHourBoundary() {
        let schedule = BreakSchedule(timer: BreakTimer(startedAt: date(12, 55, 0), minutes: 5), calendar: calendar)
        #expect(schedule.end.hour == 13 && schedule.end.minute == 10)
        #expect(schedule.warning.minute == 10)
    }
}
