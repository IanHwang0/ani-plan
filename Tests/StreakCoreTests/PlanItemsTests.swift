import Foundation
import Testing
@testable import StreakCore

private let planSample = """
# Goals

<!-- daily:start date=2026-12-14 -->
- [ ] Workout
- [ ] Gym <!-- days: mon wed fri -->
<!-- daily:end -->
<!-- dated:start -->
- [ ] 2026-12-13 Email landlord
- [x] 2026-12-13 Call mom
- [ ] 2026-12-14 Buy stamps
- [ ] 2026-12-20 Wrap gifts
<!-- dated:end -->

## This week
- [ ] Ship site

## This month
- [ ] Launch apps website
  - [x] Pick domain
  - [ ] Publish
- [ ] Read 2 books

## Streak
current: 0 · best: 0
"""

@Suite struct WeekdayTests {
    @Test func dayKnowsItsWeekday() {
        #expect(day("2026-12-14").weekday == 2)   // Monday
        #expect(day("2026-12-20").weekday == 1)   // Sunday
        #expect(day("2026-12-19").weekday == 7)   // Saturday
    }

    @Test func parsesAndFormatsDayNames() {
        #expect(Weekdays.parse("mon, Wed friday") == [2, 4, 6])
        #expect(Weekdays.parse("nothing here") == nil)
        #expect(Weekdays.format([6, 2, 4]) == "mon wed fri")
    }

    @Test func routineReadsItsDaysAndHidesTheMarker() throws {
        let doc = try GoalsDocument(text: planSample)
        #expect(doc.items.map(\.text) == ["Workout", "Gym"])
        #expect(doc.items[0].weekdays == nil)
        #expect(doc.items[1].weekdays == [2, 4, 6])
        #expect(doc.items[1].isDue(on: day("2026-12-14")))
        #expect(!doc.items[1].isDue(on: day("2026-12-15")))
    }

    @Test func addingARoutineForSomeDaysWritesTheMarker() throws {
        var doc = try GoalsDocument(text: planSample)
        try doc.addItem("Swim", weekdays: [3, 5])
        try doc.addItem("Stretch", weekdays: Set(1...7))
        #expect(doc.text.contains("- [ ] Swim <!-- days: tue thu -->"))
        #expect(doc.text.contains("- [ ] Stretch\n"))
    }

    @Test func checkingARoutineKeepsItsDays() throws {
        var doc = try GoalsDocument(text: planSample)
        try doc.setDone(true, at: 1)
        #expect(doc.text.contains("- [x] Gym <!-- days: mon wed fri -->"))
    }

    @Test func onlyDueRoutinesCountAndADayOffIsDone() throws {
        var doc = try GoalsDocument(text: planSample)
        try doc.setDone(true, at: 0)
        // Tuesday: only Workout is due.
        #expect(doc.allDone(on: day("2026-12-15")))
        // Monday: Gym is due too.
        #expect(!doc.allDone(on: day("2026-12-14")))
        // A list with only Mon/Wed/Fri routines on a Tuesday: a day off counts as done.
        var off = try GoalsDocument(text: "<!-- daily:start -->\n- [ ] Gym <!-- days: mon -->\n<!-- daily:end -->")
        #expect(off.allDone(on: day("2026-12-15")))
        // An empty list never counts.
        off = try GoalsDocument(text: "<!-- daily:start -->\n<!-- daily:end -->")
        #expect(!off.allDone(on: day("2026-12-15")))
    }
}

@Suite struct DatedItemTests {
    @Test func readsDatedItems() throws {
        let doc = try GoalsDocument(text: planSample)
        let items = doc.datedItems.map(\.item)
        #expect(items.count == 4)
        #expect(items[0] == DatedItem(text: "Email landlord", done: false, date: day("2026-12-13")))
        #expect(items[3].date == day("2026-12-20"))
    }

    @Test func rollOverMovesOnlyUnfinishedPastItems() throws {
        var doc = try GoalsDocument(text: planSample)
        doc.rollOver(to: day("2026-12-14"))
        #expect(doc.text.contains("- [ ] 2026-12-14 Email landlord <!-- since 2026-12-13 -->"))
        #expect(doc.text.contains("- [x] 2026-12-13 Call mom"))
        #expect(doc.text.contains("- [ ] 2026-12-20 Wrap gifts\n"))
        // A second day later it keeps the first day it was planned for.
        doc.rollOver(to: day("2026-12-15"))
        let moved = doc.datedItems.map(\.item).first { $0.text == "Email landlord" }
        #expect(moved?.date == day("2026-12-15"))
        #expect(moved?.since == day("2026-12-13"))
    }

    @Test func addKeepsDateOrderAndCreatesTheBlock() throws {
        var doc = try GoalsDocument(text: planSample)
        try doc.addDated("Pay rent", on: day("2026-12-15"))
        #expect(doc.datedItems.map(\.item.text) == ["Email landlord", "Call mom", "Buy stamps", "Pay rent", "Wrap gifts"])

        var bare = try GoalsDocument(text: "<!-- daily:start -->\n- [ ] A\n<!-- daily:end -->\n\n## Streak")
        try bare.addDated("Dentist", on: day("2027-01-05"))
        #expect(bare.text == "<!-- daily:start -->\n- [ ] A\n<!-- daily:end -->\n<!-- dated:start -->\n- [ ] 2027-01-05 Dentist\n<!-- dated:end -->\n\n## Streak")
    }

    @Test func editsByLineRefuseAMovedItem() throws {
        var doc = try GoalsDocument(text: planSample)
        let stamps = try #require(doc.datedItems.first { $0.item.text == "Buy stamps" })
        try doc.setDone(true, line: stamps.line, expecting: "Buy stamps")
        #expect(doc.text.contains("- [x] 2026-12-14 Buy stamps"))
        #expect(throws: GoalsError.itemChanged) {
            try doc.setDone(true, line: stamps.line, expecting: "Something else")
        }
        try doc.removeLine(stamps.line, expecting: "Buy stamps")
        #expect(!doc.text.contains("Buy stamps"))
    }

    @Test func syncRollsOverAndCountsOnlyRoutines() throws {
        // Workout and Gym done on Monday; the one-off items don't matter.
        let text = planSample.replacingOccurrences(of: "- [ ] Workout", with: "- [x] Workout")
            .replacingOccurrences(of: "- [ ] Gym", with: "- [x] Gym")
        let r = try SyncEngine.sync(text: text, history: [:], today: day("2026-12-15"))
        #expect(r.history[day("2026-12-14")] == true)
        #expect(r.text.contains("- [ ] 2026-12-15 Email landlord <!-- since 2026-12-13 -->"))
        #expect(r.text.contains("- [ ] 2026-12-15 Buy stamps <!-- since 2026-12-14 -->"))
        // Routines unchecked for the new day, and Tuesday has Gym off.
        #expect(r.document.items.allSatisfy { !$0.done })
        #expect(r.history[day("2026-12-15")] == false)
    }
}

@Suite struct BigPlanTests {
    @Test func readsPlansWithSteps() throws {
        let doc = try GoalsDocument(text: planSample)
        let month = doc.plans(.month)
        #expect(month.map(\.text) == ["Launch apps website", "Read 2 books"])
        #expect(month[0].steps.map(\.item.text) == ["Pick domain", "Publish"])
        #expect(month[0].steps.map(\.item.done) == [true, false])
        #expect(doc.plans(.year).isEmpty)
        // The weekly list ignores the month section.
        #expect(doc.weeklyItems.map(\.text) == ["Ship site"])
    }

    @Test func addsPlansStepsAndSections() throws {
        var doc = try GoalsDocument(text: planSample)
        let site = doc.plans(.month)[0]
        try doc.addStep("Post on Instagram", toPlanAt: site.line, expecting: site.text)
        try doc.addPlan("Save 1M won", scope: .month)
        try doc.addPlan("Run a 10k", scope: .year)
        let month = doc.plans(.month)
        #expect(month[0].steps.map(\.item.text) == ["Pick domain", "Publish", "Post on Instagram"])
        #expect(month.map(\.text) == ["Launch apps website", "Read 2 books", "Save 1M won"])
        #expect(doc.plans(.year).map(\.text) == ["Run a 10k"])
        #expect(doc.text.hasSuffix("## This year\n- [ ] Run a 10k\n"))
    }

    @Test func removingAPlanRemovesItsSteps() throws {
        var doc = try GoalsDocument(text: planSample)
        let site = doc.plans(.month)[0]
        try doc.removeLine(site.line, expecting: site.text)
        #expect(doc.plans(.month).map(\.text) == ["Read 2 books"])
        #expect(!doc.text.contains("Pick domain"))
    }
}

@Suite struct HolidayTests {
    @Test func namesTheGlobalHolidays() {
        #expect(Holidays.holiday(on: day("2026-12-24"))?.name == "Christmas Eve")
        #expect(Holidays.holiday(on: day("2026-12-25")) == Holiday(name: "Christmas", prop: .santaHat))
        #expect(Holidays.holiday(on: day("2026-12-31"))?.prop == .partyHat)
        #expect(Holidays.holiday(on: day("2027-01-01"))?.name == "New Year's Day")
        #expect(Holidays.holiday(on: day("2027-02-14"))?.prop == .heart)
        #expect(Holidays.holiday(on: day("2027-10-31"))?.name == "Halloween")
        #expect(Holidays.holiday(on: day("2026-12-14")) == nil)
    }

    @Test func followsThePlannerDayNotMidnight() {
        // 02:00 on the 25th with a 04:00 reset is still Christmas Eve.
        let clock = DayClock(resetHour: 4, timeZone: TimeZone(identifier: "Asia/Seoul")!)
        let d = clock.day(for: date("2026-12-25 02:00", TimeZone(identifier: "Asia/Seoul")!))
        #expect(Holidays.holiday(on: d)?.name == "Christmas Eve")
    }
}

@Suite struct TodayListTests {
    @Test func listsDueRoutinesThenTodaysItems() throws {
        var doc = try GoalsDocument(text: planSample)
        doc.rollOver(to: day("2026-12-15"))
        // Tuesday: Gym is off; yesterday's open items moved here.
        let tue = doc.today(on: day("2026-12-15"))
        #expect(tue.map(\.text) == ["Workout", "Email landlord", "Buy stamps"])
        #expect(tue[0].kind == .routine(weekdays: nil))
        #expect(tue[1].kind == .once(since: day("2026-12-13")))
        #expect(tue[2].kind == .once(since: day("2026-12-14")))
        #expect(!tue[1].isRoutine)
        // The row's line and text are enough to check it off.
        try doc.setDone(true, line: tue[2].line, expecting: tue[2].text)
        #expect(doc.today(on: day("2026-12-15"))[2].done)
    }

    @Test func upcomingIsSoonestFirst() throws {
        var doc = try GoalsDocument(text: planSample)
        try doc.addDated("Pay rent", on: day("2026-12-16"))
        #expect(doc.upcoming(after: day("2026-12-14")).map(\.item.text) == ["Pay rent", "Wrap gifts"])
    }
}

@Suite struct DayMathTests {
    @Test func daysUntilCountsAcrossMonthsAndYears() {
        #expect(day("2026-12-14").days(until: day("2026-12-20")) == 6)
        #expect(day("2026-12-31").days(until: day("2027-01-01")) == 1)
        #expect(day("2027-03-01").days(until: day("2027-02-28")) == -1)
        #expect(day("2026-12-14").days(until: day("2026-12-14")) == 0)
    }

    @Test func weekdayLabelsReadLikePeopleSayThem() {
        #expect(Weekdays.short([2, 3, 4, 5, 6]) == "Weekdays")
        #expect(Weekdays.short([1, 7]) == "Weekends")
        #expect(Weekdays.short([1, 2, 4]) == "Mon, Wed, Sun")
        #expect(Weekdays.short(Set(1...7)) == "Every day")
    }
}
