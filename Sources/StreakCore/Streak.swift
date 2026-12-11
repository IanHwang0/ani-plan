/// Streak rules: a day counts only if every daily item was checked that day.
/// An unfinished *today* does not break the streak; it just doesn't add to it yet.
public enum Streak {
    public static func current(history: [Day: Bool], today: Day) -> Int {
        var day = history[today] == true ? today : today.adding(days: -1)
        var count = 0
        while history[day] == true {
            count += 1
            day = day.adding(days: -1)
        }
        return count
    }

    public static func longest(history: [Day: Bool]) -> Int {
        let doneDays = history.filter(\.value).keys.sorted()
        var best = 0
        var run = 0
        var previous: Day?
        for day in doneDays {
            run = (previous.map { $0.adding(days: 1) == day } ?? false) ? run + 1 : 1
            best = max(best, run)
            previous = day
        }
        return best
    }
}
