import Testing
@testable import StreakCore

@Suite struct WeeklyTests {
    let text = """
    ## Daily
    <!-- daily:start date=2026-12-11 -->
    - [ ] daily one
    <!-- daily:end -->

    ## 이번 주
    - [ ] 과외 모집 글
      - [ ] nested note stays out
    - [x] 위젯 비교
    * [ ] star bullet

    ## 다음
    - [ ] not weekly
    """

    @Test func readsTopLevelItemsUntilNextHeading() throws {
        let doc = try GoalsDocument(text: text)
        #expect(doc.hasWeeklySection)
        #expect(doc.weeklyItems.map(\.text) == ["과외 모집 글", "위젯 비교", "star bullet"])
        #expect(doc.weeklyItems.map(\.done) == [false, true, false])
        #expect(doc.items.map(\.text) == ["daily one"]) // daily list unaffected
    }

    @Test func toggleRewritesOnlyThatLine() throws {
        var doc = try GoalsDocument(text: text)
        try doc.setWeeklyDone(true, at: 0)
        try doc.setWeeklyDone(false, at: 1)
        let expected = text
            .replacingOccurrences(of: "- [ ] 과외 모집 글", with: "- [x] 과외 모집 글")
            .replacingOccurrences(of: "- [x] 위젯 비교", with: "- [ ] 위젯 비교")
        #expect(doc.text == expected)
        #expect(throws: GoalsError.self) { try doc.setWeeklyDone(true, at: 9) }
    }

    @Test func englishHeadingAndMissingSection() throws {
        let en = try GoalsDocument(text: "<!-- daily:start -->\n<!-- daily:end -->\n### This week\n- [ ] ship")
        #expect(en.weeklyItems.map(\.text) == ["ship"])
        let none = try GoalsDocument(text: "<!-- daily:start -->\n<!-- daily:end -->")
        #expect(!none.hasWeeklySection && none.weeklyItems.isEmpty)
    }

    @Test func dailyRolloverLeavesWeeklyChecked() throws {
        let checked = text.replacingOccurrences(of: "- [ ] 과외 모집 글", with: "- [x] 과외 모집 글")
        let result = try SyncEngine.sync(text: checked, history: [:], today: Day(year: 2026, month: 12, day: 12))
        let doc = try GoalsDocument(text: result.text)
        #expect(doc.weeklyItems.first?.done == true)
    }
}

@Suite struct BulletTests {
    @Test func starBulletIsKept() throws {
        var doc = try GoalsDocument(text: "<!-- daily:start -->\n* [ ] a\n<!-- daily:end -->\n## 이번 주\n* [ ] b")
        try doc.setDone(true, at: 0)
        try doc.setWeeklyDone(true, at: 0)
        #expect(doc.text == "<!-- daily:start -->\n* [x] a\n<!-- daily:end -->\n## 이번 주\n* [x] b")
    }
}
