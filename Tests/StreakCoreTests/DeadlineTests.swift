import Foundation
import Testing
@testable import StreakCore

@Suite struct DeadlineTests {
    let seoul = TimeZone(identifier: "Asia/Seoul")!
    var clock: DayClock { DayClock(resetHour: 4, resetMinute: 0, timeZone: seoul) }

    func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int = 0) -> Date {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = seoul
        return c.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
    }

    @Test func nextResetIsTomorrowAt4BeforeMidnight() {
        #expect(clock.nextReset(after: date(2026, 12, 11, 22)) == date(2026, 12, 12, 4))
    }

    @Test func nextResetAfterMidnightIsSameCalendarDay() {
        #expect(clock.nextReset(after: date(2026, 12, 12, 2)) == date(2026, 12, 12, 4))
    }

    @Test func nextResetRightAtResetIsNextDay() {
        #expect(clock.nextReset(after: date(2026, 12, 12, 4)) == date(2026, 12, 13, 4))
    }

    @Test func riskLevelsByRemainingTime() {
        let d = Deadline()
        #expect(d.risk(now: date(2026, 12, 11, 20), clock: clock, allDone: false, itemCount: 3)
                == .open(remaining: 8 * 3600))
        #expect(d.risk(now: date(2026, 12, 12, 0), clock: clock, allDone: false, itemCount: 3)
                == .warning(remaining: 4 * 3600))
        #expect(d.risk(now: date(2026, 12, 12, 3, 30), clock: clock, allDone: false, itemCount: 3)
                == .urgent(remaining: 1800))
    }

    @Test func doneOrEmptyIsSafe() {
        let d = Deadline()
        let late = date(2026, 12, 12, 3, 30)
        #expect(d.risk(now: late, clock: clock, allDone: true, itemCount: 3) == .safe)
        #expect(d.risk(now: late, clock: clock, allDone: false, itemCount: 0) == .safe)
    }

    @Test func formatsHoursAndMinutes() {
        #expect(Deadline.format(3 * 3600 + 20 * 60) == "3h 20m")
        #expect(Deadline.format(45 * 60 + 30) == "45m")
    }

    @Test func recentDaysOldestFirstWithTodayLast() {
        let today = Day(year: 2026, month: 12, day: 11)
        let history: [Day: Bool] = [
            Day(year: 2026, month: 12, day: 10): true,
            Day(year: 2026, month: 12, day: 9): false,
            today: false,
        ]
        let marks = Streak.recent(history: history, today: today, count: 4)
        #expect(marks.map(\.day.description) == ["2026-12-08", "2026-12-09", "2026-12-10", "2026-12-11"])
        #expect(marks.map(\.state) == [.noRecord, .missed, .done, .today(done: false)])
    }
}
