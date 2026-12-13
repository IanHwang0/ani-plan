import Foundation

/// What the pet wears on a holiday or in the weather. Raw values are the file names in Assets/Props.
public enum PetProp: String, CaseIterable, Sendable {
    case santaHat = "santa-hat"
    case partyHat = "party-hat"
    case witchHat = "witch-hat"
    case heart
    case umbrella
    case knitHat = "knit-hat"
}

public struct Holiday: Equatable, Sendable {
    /// Shown in the planner's header in place of "Today".
    public let name: String
    public let prop: PetProp?

    public init(name: String, prop: PetProp?) {
        self.name = name
        self.prop = prop
    }
}

/// Holidays computed on the Mac: no network, no permissions.
/// Only days marked the same way almost everywhere for now. Regional sets (US, lunar) can be
/// added as more rules with their own region list.
public enum Holidays {
    private struct Rule {
        let month: Int
        let day: Int
        let holiday: Holiday
    }

    private static let global: [Rule] = [
        Rule(month: 1, day: 1, holiday: Holiday(name: "New Year's Day", prop: .partyHat)),
        Rule(month: 2, day: 14, holiday: Holiday(name: "Valentine's Day", prop: .heart)),
        Rule(month: 10, day: 31, holiday: Holiday(name: "Halloween", prop: .witchHat)),
        Rule(month: 12, day: 24, holiday: Holiday(name: "Christmas Eve", prop: .santaHat)),
        Rule(month: 12, day: 25, holiday: Holiday(name: "Christmas", prop: .santaHat)),
        Rule(month: 12, day: 31, holiday: Holiday(name: "New Year's Eve", prop: .partyHat)),
    ]

    /// The holiday on `day` (the planner's day, which starts at the reset hour), if any.
    public static func holiday(on day: Day) -> Holiday? {
        global.first { $0.month == day.month && $0.day == day.day }?.holiday
    }
}
