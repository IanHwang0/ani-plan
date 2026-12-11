import Foundation
import Testing
@testable import StreakCore

@Suite struct ReminderTests {
    let seoul = TimeZone(identifier: "Asia/Seoul")!
    var clock: DayClock { DayClock(resetHour: 4, resetMinute: 0, timeZone: seoul) }
    func date(_ d: Int, _ h: Int, _ mi: Int = 0) -> Date {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = seoul
        return c.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h, minute: mi))!
    }
    let today = Day(year: 2026, month: 12, day: 11)

    @Test func firesAfterEightWhenOpen() {
        let r = Reminder()
        #expect(!r.shouldFire(now: date(11, 19, 59), clock: clock, allDone: false, itemCount: 2, lastFired: nil))
        #expect(r.shouldFire(now: date(11, 20, 0), clock: clock, allDone: false, itemCount: 2, lastFired: nil))
        // Still the same logical day after midnight.
        #expect(r.shouldFire(now: date(12, 1), clock: clock, allDone: false, itemCount: 2, lastFired: nil))
    }

    @Test func onlyOncePerDayAndNotWhenDone() {
        let r = Reminder()
        let late = date(11, 21)
        #expect(!r.shouldFire(now: late, clock: clock, allDone: false, itemCount: 2, lastFired: today))
        #expect(!r.shouldFire(now: late, clock: clock, allDone: true, itemCount: 2, lastFired: nil))
        #expect(!r.shouldFire(now: late, clock: clock, allDone: false, itemCount: 0, lastFired: nil))
        // Next logical day fires again.
        #expect(r.shouldFire(now: date(12, 20), clock: clock, allDone: false, itemCount: 2, lastFired: today))
    }

    @Test func afterMidnightReminderTime() {
        let r = Reminder(hour: 1, minute: 0)
        #expect(r.moment(in: date(11, 22), clock: clock) == date(12, 1))
        #expect(!r.shouldFire(now: date(11, 23), clock: clock, allDone: false, itemCount: 1, lastFired: nil))
    }

    @Test func parsesConfig() {
        #expect(Reminder.from(config: nil) == Reminder())
        #expect(Reminder.from(config: "off") == nil)
        #expect(Reminder.from(config: "21:30") == Reminder(hour: 21, minute: 30))
        #expect(Reminder.from(config: "25:00") == Reminder())
    }

    @Test func oldConfigWithoutReminderStillDecodes() throws {
        let json = #"{"goalsPath":"/x","resetHour":4,"resetMinute":0}"#
        let c = try JSONDecoder().decode(WidgetConfig.self, from: Data(json.utf8))
        #expect(c.reminder == nil)
    }
}
