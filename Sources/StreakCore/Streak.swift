/// Streak rules: a day counts only if every daily item was checked that day.
/// An unfinished *today* does not break the streak; it just doesn't add to it yet.
///
/// Rest days: every `daysPerRestDay` finished days earn one rest day (at most
/// `maxRestDays` saved). A missed day uses a saved rest day instead of breaking the
/// streak. The missed day still doesn't add to the count.
public enum Streak {
    public static let daysPerRestDay = 7
    public static let maxRestDays = 1

    public static func current(history: [Day: Bool], today: Day) -> Int {
        let last = history[today] == true ? today : today.adding(days: -1)
        return walk(history: history, through: last).current
    }

    public static func longest(history: [Day: Bool]) -> Int {
        guard let last = history.keys.max() else { return 0 }
        return walk(history: history, through: last).best
    }

    /// Rest days saved and ready to use after `today` (shown in the widget).
    public static func restDays(history: [Day: Bool], today: Day) -> Int {
        let last = history[today] == true ? today : today.adding(days: -1)
        return walk(history: history, through: last).rest
    }

    /// Goes day by day from the first recorded day through `last`.
    private static func walk(history: [Day: Bool], through last: Day) -> (current: Int, best: Int, rest: Int) {
        guard let first = history.filter(\.value).keys.min(), first <= last else { return (0, 0, 0) }
        var run = 0, best = 0, rest = 0, sinceEarned = 0
        var day = first
        while day <= last {
            if history[day] == true {
                run += 1
                sinceEarned += 1
                if sinceEarned == daysPerRestDay {
                    sinceEarned = 0
                    rest = min(maxRestDays, rest + 1)
                }
                best = max(best, run)
            } else if rest > 0 {
                rest -= 1
            } else {
                run = 0
                sinceEarned = 0
            }
            day = day.adding(days: 1)
        }
        return (run, best, rest)
    }
}
