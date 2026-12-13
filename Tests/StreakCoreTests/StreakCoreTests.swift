import Foundation
import Testing
@testable import StreakCore

let sample = """
# GOALS

## Daily
하루 성공 = 아래 항목을 모두 완료.
<!-- daily:start date=2026-12-10 -->
- [ ] 자기관리: 코어 운동 5분
- [ ] 개발/자동화: 커밋 1개
- [ ] 스피치: 15분
<!-- daily:end -->

## Streak
current: 0 · best: 0

## 이번 주
- [ ] 과외 모집 글 직접 게시
"""

func day(_ s: String) -> Day { Day(s)! }

func date(_ s: String, _ tz: TimeZone) -> Date {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = tz
    f.dateFormat = "yyyy-MM-dd HH:mm"
    return f.date(from: s)!
}

@Suite("Reset time")
struct ResetTimeTests {
    let seoul = TimeZone(identifier: "Asia/Seoul")!

    @Test func beforeResetBelongsToPreviousDay() {
        let clock = DayClock(resetHour: 4, timeZone: seoul)
        #expect(clock.day(for: date("2026-12-12 03:59", seoul)) == day("2026-12-11"))
    }

    @Test func atResetStartsNewDay() {
        let clock = DayClock(resetHour: 4, timeZone: seoul)
        #expect(clock.day(for: date("2026-12-12 04:00", seoul)) == day("2026-12-12"))
    }

    @Test func midnightResetAndMinutes() {
        let midnight = DayClock(resetHour: 0, timeZone: seoul)
        #expect(midnight.day(for: date("2026-12-12 00:00", seoul)) == day("2026-12-12"))
        let halfPast = DayClock(resetHour: 2, resetMinute: 30, timeZone: seoul)
        #expect(halfPast.day(for: date("2026-12-12 02:29", seoul)) == day("2026-12-11"))
        #expect(halfPast.day(for: date("2026-12-12 02:30", seoul)) == day("2026-12-12"))
    }

    @Test func rolloverHappensOnlyAfterReset() throws {
        let clock = DayClock(resetHour: 4, timeZone: seoul)
        let text = sample.replacingOccurrences(of: "date=2026-12-10", with: "date=2026-12-11")
            .replacingOccurrences(of: "- [ ] 스피치", with: "- [x] 스피치")
        let before = try SyncEngine.sync(text: text, history: [:], today: clock.day(for: date("2026-12-12 03:30", seoul)))
        #expect(before.document.items[2].done)
        let after = try SyncEngine.sync(text: text, history: [:], today: clock.day(for: date("2026-12-12 04:01", seoul)))
        #expect(!after.document.items[2].done)
        #expect(after.document.blockDate == day("2026-12-12"))
    }

    @Test func dayArithmeticCrossesMonthAndYear() {
        #expect(day("2026-12-31").adding(days: 1) == day("2027-01-01"))
        #expect(day("2027-03-01").adding(days: -1) == day("2027-02-28"))
    }
}

@Suite("Check-off")
struct CheckOffTests {
    @Test func parsesItems() throws {
        let doc = try GoalsDocument(text: sample)
        #expect(doc.items.map(\.text) == ["자기관리: 코어 운동 5분", "개발/자동화: 커밋 1개", "스피치: 15분"])
        #expect(doc.items.allSatisfy { !$0.done })
        #expect(doc.blockDate == day("2026-12-10"))
    }

    @Test func checkingWritesOnlyThatLine() throws {
        var doc = try GoalsDocument(text: sample)
        try doc.setDone(true, at: 1)
        let before = sample.components(separatedBy: "\n")
        let after = doc.text.components(separatedBy: "\n")
        let changed = zip(before, after).enumerated().filter { $0.element.0 != $0.element.1 }
        #expect(changed.count == 1)
        #expect(changed.first?.element.1 == "- [x] 개발/자동화: 커밋 1개")
    }

    @Test func weeklyChecklistOutsideBlockIsNotAnItem() throws {
        let doc = try GoalsDocument(text: sample)
        #expect(!doc.items.contains { $0.text.contains("과외") })
    }

    @Test func uncheckRoundTrips() throws {
        var doc = try GoalsDocument(text: sample)
        try doc.setDone(true, at: 0)
        try doc.setDone(false, at: 0)
        #expect(doc.text == sample)
    }

    @Test func outOfRangeThrows() throws {
        var doc = try GoalsDocument(text: sample)
        #expect(throws: GoalsError.itemIndexOutOfRange(5)) { try doc.setDone(true, at: 5) }
    }

    @Test func userSetsOwnItems() throws {
        var doc = try GoalsDocument(text: sample)
        try doc.addItem("  독서 20분 ")
        #expect(doc.items.last == DailyItem(text: "독서 20분", done: false))
        try doc.removeItem(at: 0)
        #expect(doc.items.map(\.text) == ["개발/자동화: 커밋 1개", "스피치: 15분", "독서 20분"])
        #expect(throws: GoalsError.emptyItemText) { try doc.addItem("   ") }
    }

    @Test func addToEmptyBlock() throws {
        var doc = try GoalsDocument(text: "<!-- daily:start -->\n<!-- daily:end -->")
        try doc.addItem("첫 항목")
        #expect(doc.text == "<!-- daily:start -->\n- [ ] 첫 항목\n<!-- daily:end -->")
    }

    @Test func missingBlockIsAnError() {
        #expect(throws: GoalsError.missingDailyBlock) { try GoalsDocument(text: "# GOALS\n- [ ] x") }
    }
}

@Suite("Streak")
struct StreakTests {
    @Test func onlyFullDaysCount() {
        let h: [Day: Bool] = [day("2026-12-09"): true, day("2026-12-10"): false, day("2026-12-11"): true]
        #expect(Streak.current(history: h, today: day("2026-12-11")) == 1)
    }

    @Test func unfinishedTodayKeepsYesterdaysStreak() {
        let h: [Day: Bool] = [day("2026-12-09"): true, day("2026-12-10"): true, day("2026-12-11"): false]
        #expect(Streak.current(history: h, today: day("2026-12-11")) == 2)
    }

    @Test func missedDayBreaksStreak() {
        let h: [Day: Bool] = [day("2026-12-08"): true, day("2026-12-09"): true]
        #expect(Streak.current(history: h, today: day("2026-12-11")) == 0)
        #expect(Streak.longest(history: h) == 2)
    }

    /// Marks `count` days in a row as done, starting at `start`.
    private func run(_ start: String, _ count: Int) -> [Day: Bool] {
        var h: [Day: Bool] = [:]
        for i in 0..<count { h[day(start).adding(days: i)] = true }
        return h
    }

    @Test func sevenDaysEarnARestDay() {
        // Dec 1-7 done, Dec 8 missed, Dec 9-10 done.
        var h = run("2026-12-01", 7)
        h[day("2026-12-08")] = false
        h.merge(run("2026-12-09", 2)) { $1 }
        #expect(Streak.current(history: h, today: day("2026-12-10")) == 9)
        #expect(Streak.longest(history: h) == 9)
        #expect(Streak.restDays(history: h, today: day("2026-12-10")) == 0)
    }

    @Test func restDaysDoNotPileUp() {
        // 14 days done saves only one rest day, so two missed days in a row still break it.
        var h = run("2026-12-01", 14)
        #expect(Streak.restDays(history: h, today: day("2026-12-14")) == 1)
        h[day("2026-12-15")] = false
        h[day("2026-12-16")] = false
        h[day("2026-12-17")] = true
        #expect(Streak.current(history: h, today: day("2026-12-17")) == 1)
        #expect(Streak.longest(history: h) == 14)
    }

    @Test func sixDaysEarnNothing() {
        var h = run("2026-12-01", 6)
        h[day("2026-12-08")] = true
        #expect(Streak.current(history: h, today: day("2026-12-08")) == 1)
    }

    @Test func yesterdayMissedUsesRestDayWhileTodayIsOpen() {
        var h = run("2026-12-01", 7)
        h[day("2026-12-09")] = false
        #expect(Streak.current(history: h, today: day("2026-12-09")) == 7)
    }

    @Test func partialCompletionDoesNotCount() throws {
        var text = sample.replacingOccurrences(of: "date=2026-12-10", with: "date=2026-12-11")
        text = text.replacingOccurrences(of: "- [ ] 자기관리", with: "- [x] 자기관리")
            .replacingOccurrences(of: "- [ ] 개발", with: "- [x] 개발")
        let r = try SyncEngine.sync(text: text, history: [:], today: day("2026-12-11"))
        #expect(r.current == 0)
        #expect(r.history[day("2026-12-11")] == false)
    }

    @Test func checkingLastItemExtendsStreakAndWritesStreakLine() throws {
        let text = sample.replacingOccurrences(of: "date=2026-12-10", with: "date=2026-12-11")
        let history: [Day: Bool] = [day("2026-12-09"): true, day("2026-12-10"): true]
        let r = try SyncEngine.apply(text: text, history: history, today: day("2026-12-11")) { doc in
            for i in 0..<3 { try doc.setDone(true, at: i) }
        }
        #expect(r.current == 3)
        #expect(r.best == 3)
        #expect(r.text.contains("\ncurrent: 3 · best: 3\n"))
    }

    @Test func uncheckingTakesTodayBackOut() throws {
        let text = sample.replacingOccurrences(of: "date=2026-12-10", with: "date=2026-12-11")
        let done = try SyncEngine.apply(text: text, history: [day("2026-12-10"): true], today: day("2026-12-11")) { doc in
            for i in 0..<3 { try doc.setDone(true, at: i) }
        }
        #expect(done.current == 2)
        let undone = try SyncEngine.apply(text: done.text, history: done.history, today: day("2026-12-11")) { doc in
            try doc.setDone(false, at: 2)
        }
        #expect(undone.current == 1)
        #expect(undone.best == 2) // best never goes down
    }

    @Test func emptyChecklistNeverCounts() throws {
        let r = try SyncEngine.sync(text: "<!-- daily:start date=2026-12-11 -->\n<!-- daily:end -->",
                                    history: [:], today: day("2026-12-11"))
        #expect(r.history[day("2026-12-11")] == false)
        #expect(r.current == 0)
    }

    @Test func keepsHigherBestFromFile() throws {
        let text = sample.replacingOccurrences(of: "best: 0", with: "best: 12")
        let r = try SyncEngine.sync(text: text, history: [:], today: day("2026-12-11"))
        #expect(r.best == 12)
    }
}

@Suite("Rollover")
struct RolloverTests {
    @Test func newDayRecordsYesterdayAndUnchecks() throws {
        let text = sample.replacingOccurrences(of: "- [ ]", with: "- [x]")
        let r = try SyncEngine.sync(text: text, history: [:], today: day("2026-12-11"))
        #expect(r.history[day("2026-12-10")] == true)
        #expect(r.document.blockDate == day("2026-12-11"))
        #expect(r.document.items.allSatisfy { !$0.done })
        #expect(r.current == 1) // yesterday counts, today still open
        // The weekly checklist outside the block keeps its state.
        #expect(r.text.contains("- [x] 과외 모집 글 직접 게시"))
    }

    @Test func daysAwayBreakTheStreak() throws {
        let text = sample.replacingOccurrences(of: "- [ ]", with: "- [x]")
        let r = try SyncEngine.sync(text: text, history: [day("2026-12-09"): true], today: day("2026-12-13"))
        #expect(r.history[day("2026-12-10")] == true)
        #expect(r.current == 0)
        #expect(r.best == 2)
    }

    @Test func syncIsIdempotent() throws {
        let once = try SyncEngine.sync(text: sample, history: [:], today: day("2026-12-11"))
        let twice = try SyncEngine.sync(text: once.text, history: once.history, today: day("2026-12-11"))
        #expect(twice.text == once.text)
        #expect(twice.history == once.history)
    }

    @Test func missingDateGetsToday() throws {
        let text = sample.replacingOccurrences(of: " date=2026-12-10", with: "")
        let r = try SyncEngine.sync(text: text, history: [:], today: day("2026-12-11"))
        #expect(r.text.contains("<!-- daily:start date=2026-12-11 -->"))
    }
}

@Suite("GOALS.md two-way sync on disk")
struct FileSyncTests {
    func tempDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("streak-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func widgetCheckWritesFile() throws {
        let dir = try tempDir()
        let file = GoalsFile(url: dir.appendingPathComponent("GOALS.md"))
        try sample.write(to: file.url, atomically: true, encoding: .utf8)

        let original = try file.read()
        let r = try SyncEngine.apply(text: original, history: [:], today: day("2026-12-11")) { try $0.setDone(true, at: 0) }
        #expect(try file.writeIfChanged(r.text, original: original))

        let onDisk = try file.read()
        #expect(onDisk.contains("- [x] 자기관리: 코어 운동 5분"))
        #expect(onDisk.contains("<!-- daily:start date=2026-12-11 -->"))
        #expect(onDisk.contains("## 이번 주\n- [ ] 과외 모집 글 직접 게시"))
    }

    @Test func externalEditIsPickedUp() throws {
        let dir = try tempDir()
        let file = GoalsFile(url: dir.appendingPathComponent("GOALS.md"))
        let today = day("2026-12-11")
        let start = try SyncEngine.sync(text: sample, history: [:], today: today)
        try start.text.write(to: file.url, atomically: true, encoding: .utf8)

        // Someone edits GOALS.md in an editor: checks everything and adds an item.
        var edited = try file.read().replacingOccurrences(of: "- [ ]", with: "- [x]")
        edited = edited.replacingOccurrences(of: "<!-- daily:end -->", with: "- [x] 독서\n<!-- daily:end -->")
        try edited.write(to: file.url, atomically: true, encoding: .utf8)

        let r = try SyncEngine.sync(text: try file.read(), history: start.history, today: today)
        #expect(r.document.items.count == 4)
        #expect(r.document.allDone)
        #expect(r.current == 1)
        #expect(try file.writeIfChanged(r.text, original: edited))
        #expect(try file.read().contains("current: 1 · best: 1"))
    }

    @Test func noWriteWhenNothingChanged() throws {
        let dir = try tempDir()
        let file = GoalsFile(url: dir.appendingPathComponent("GOALS.md"))
        let r = try SyncEngine.sync(text: sample, history: [:], today: day("2026-12-11"))
        try r.text.write(to: file.url, atomically: true, encoding: .utf8)
        let again = try SyncEngine.sync(text: try file.read(), history: r.history, today: day("2026-12-11"))
        #expect(try !file.writeIfChanged(again.text, original: try file.read()))
    }

    @Test func historyAndConfigPersist() throws {
        let dir = try tempDir()
        let store = StateStore(directory: dir)
        let config = try store.loadConfig()
        #expect(config.resetHour == 4)
        // A new install keeps its list beside its state (or in the 0.3 spot if that file exists).
        #expect(config.goalsPath == WidgetConfig.firstConfig(stateDirectory: dir).goalsPath)
        #expect(try store.loadConfig() == config)
        let h: [Day: Bool] = [day("2026-12-10"): true, day("2026-12-11"): false]
        try store.saveHistory(h)
        #expect(store.loadHistory() == h)
    }
}
