import Testing
@testable import StreakCore

@Suite struct MonthHistoryTests {
    func d(_ m: Int, _ day: Int, _ y: Int = 2026) -> Day { Day(year: y, month: m, day: day) }

    @Test func layoutStartsOnTheRightWeekday() {
        // 2026-12-01 is a Tuesday → one blank (Monday).
        let m = MonthHistory.build(year: 2026, month: 12, history: [:], today: d(12, 11))
        #expect(m.leadingBlanks == 1)
        #expect(m.days.count == 31)
        // 2026-02 has 28 days and starts on a Sunday → six blanks.
        let feb = MonthHistory.build(year: 2026, month: 2, history: [:], today: d(12, 11))
        #expect(feb.days.count == 28)
        #expect(feb.leadingBlanks == 6)
    }

    @Test func countsAndStates() {
        let history = [d(12, 8): true, d(12, 9): false, d(12, 10): true, d(12, 20): true]
        let m = MonthHistory.build(year: 2026, month: 12, history: history, today: d(12, 11))
        #expect(m.days[7].state == .done)
        #expect(m.days[8].state == .missed)
        #expect(m.days[10].state == .today(done: false))
        #expect(m.days[19].state == .noRecord) // future, even if recorded
        #expect(m.doneCount == 2)
        #expect(m.countedDays == 3)        // open today isn't counted yet
        #expect(m.rate == 2.0 / 3.0)
        #expect(MonthHistory.build(year: 2026, month: 11, history: [:], today: d(12, 11)).rate == nil)
    }

    @Test func todayCountsOnceDone() {
        let m = MonthHistory.build(year: 2026, month: 12, history: [d(12, 11): true], today: d(12, 11))
        #expect(m.days[10].state == .today(done: true))
        #expect(m.doneCount == 1 && m.countedDays == 1)
    }

    @Test func shiftAcrossYears() {
        #expect(MonthHistory.shift(year: 2026, month: 12, by: 1) == (2027, 1))
        #expect(MonthHistory.shift(year: 2027, month: 1, by: -1) == (2026, 12))
        #expect(MonthHistory.shift(year: 2026, month: 3, by: -14) == (2025, 1))
    }

    @Test func csvIsSortedWithHeader() {
        let csv = HistoryCSV.make(history: [d(12, 10): true, d(12, 9): false])
        #expect(csv == "date,status\n2026-12-09,missed\n2026-12-10,done\n")
        #expect(HistoryCSV.make(history: [:]) == "date,status\n")
    }
}
