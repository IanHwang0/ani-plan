import Testing
@testable import StreakCore

@Suite struct CityQueryTests {
    @Test func latinNamesGoOutAsTyped() {
        #expect(CityQuery.plan(for: "  New York ") == .init(text: "New York", nearKorea: false, country: nil))
        #expect(CityQuery.plan(for: "São Paulo") == .init(text: "São Paulo", nearKorea: false, country: nil))
        #expect(CityQuery.plan(for: "東京") == .init(text: "東京", nearKorea: false, country: nil))
    }

    @Test func koreanNamesAreRomanizedAndKeptInKorea() {
        // Apple Maps finds these romanized forms in Korea (checked by hand on 2026-12-14).
        #expect(CityQuery.plan(for: "서울") == .init(text: "seoul", nearKorea: true, country: "KR"))
        #expect(CityQuery.plan(for: "부산") == .init(text: "busan", nearKorea: true, country: "KR"))
        #expect(CityQuery.plan(for: "제주") == .init(text: "jeju", nearKorea: true, country: "KR"))
        #expect(CityQuery.plan(for: "대구").text == "daegu")
        #expect(CityQuery.plan(for: "인천").text == "incheon")
    }

    @Test func spotsHangul() {
        #expect(CityQuery.containsHangul("서울"))
        #expect(CityQuery.containsHangul("Seoul 강남"))
        #expect(CityQuery.containsHangul("ㅅㅇ"))
        #expect(!CityQuery.containsHangul("Seoul"))
        #expect(!CityQuery.containsHangul("東京"))
    }
}

@Suite struct LoginItemDefaultTests {
    private let home = "/Users/someone"

    @Test func turnsOnOnceFromApplications() {
        #expect(LoginItemDefault.shouldApply(alreadyApplied: false, bundlePath: "/Applications/AniPlan.app", homeDirectory: home))
        #expect(LoginItemDefault.shouldApply(alreadyApplied: false, bundlePath: "/Users/someone/Applications/AniPlan.app", homeDirectory: home + "/"))
        #expect(!LoginItemDefault.shouldApply(alreadyApplied: true, bundlePath: "/Applications/AniPlan.app", homeDirectory: home))
    }

    @Test func leavesOtherCopiesAlone() {
        for path in ["/Users/someone/Downloads/AniPlan.app",
                     "/Users/someone/Dev/streak-widget/build/AniPlan.app",
                     "/private/var/folders/xy/T/AppTranslocation/1234/d/AniPlan.app",
                     "/Users/someone/Dev/streak-widget/.build/debug", // swift run: no bundle
                     "/Applications"] {
            #expect(!LoginItemDefault.shouldApply(alreadyApplied: false, bundlePath: path, homeDirectory: home))
        }
    }
}
