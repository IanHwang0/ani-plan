import Testing
@testable import StreakCore

@Suite struct BackfillTests {
    let today = Day(year: 2026, month: 12, day: 11)
    var yesterday: Day { today.adding(days: -1) }

    func goals(date: Day, checked: Bool) -> String {
        """
        # Goals

        <!-- daily:start date=\(date) -->
        - [\(checked ? "x" : " ")] Study
        <!-- daily:end -->

        current: 0 · best: 0
        """
    }

    @Test func markingYesterdayDoneRestoresTheStreak() throws {
        let history: [Day: Bool] = [today.adding(days: -2): true, yesterday: false]
        let r = try SyncEngine.backfill(text: goals(date: today, checked: true), history: history,
                                        today: today, day: yesterday, done: true)
        #expect(r.history[yesterday] == true)
        #expect(r.current == 3)
        #expect(r.text.contains("current: 3 · best: 3"))
    }

    @Test func unmarkingLowersCurrentButKeepsBest() throws {
        let history: [Day: Bool] = [today.adding(days: -2): true, yesterday: true]
        let r = try SyncEngine.backfill(text: goals(date: today, checked: true), history: history,
                                        today: today, day: yesterday, done: false)
        #expect(r.current == 1)
        #expect(r.best == 3)
    }

    @Test func staleBlockRollsOverBeforeBackfill() throws {
        // The app was closed overnight: the block is still yesterday's, unfinished.
        let r = try SyncEngine.backfill(text: goals(date: yesterday, checked: false), history: [:],
                                        today: today, day: yesterday, done: true)
        #expect(r.history[yesterday] == true)
        #expect(r.text.contains("date=\(today)"))
    }

    @Test func olderDaysAreRefused() {
        #expect(throws: BackfillError.notYesterday(today.adding(days: -2))) {
            try SyncEngine.backfill(text: goals(date: today, checked: false), history: [:],
                                    today: today, day: today.adding(days: -2), done: true)
        }
    }
}
