import Foundation

/// One calendar month of day marks, laid out for a Monday-first grid.
public struct MonthHistory: Equatable, Sendable {
    public var year: Int
    public var month: Int
    /// Blank cells before the 1st so it lands under its weekday (Monday = 0).
    public var leadingBlanks: Int
    public var days: [DayMark]
    /// Days done / days that are over and in range (today only counts once it's done).
    public var doneCount: Int
    public var countedDays: Int

    public var rate: Double? { countedDays == 0 ? nil : Double(doneCount) / Double(countedDays) }

    /// `today` decides which day is "in progress"; days after it are `.noRecord`.
    public static func build(year: Int, month: Int, history: [Day: Bool], today: Day) -> MonthHistory {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let first = calendar.date(from: DateComponents(year: year, month: month, day: 1))!
        let length = calendar.range(of: .day, in: .month, for: first)!.count
        let weekday = calendar.component(.weekday, from: first) // Sunday = 1
        let blanks = (weekday + 5) % 7

        var marks: [DayMark] = []
        var done = 0, counted = 0
        for d in 1...length {
            let day = Day(year: year, month: month, day: d)
            let state: DayMark.State
            if day == today {
                let isDone = history[day] == true
                state = .today(done: isDone)
                if isDone { done += 1; counted += 1 }
            } else if day > today {
                state = .noRecord
            } else {
                switch history[day] {
                case true?: state = .done; done += 1; counted += 1
                case false?: state = .missed; counted += 1
                case nil: state = .noRecord
                }
            }
            marks.append(DayMark(day: day, state: state))
        }
        return MonthHistory(year: year, month: month, leadingBlanks: blanks, days: marks,
                            doneCount: done, countedDays: counted)
    }

    /// (year, month) shifted by `delta` months.
    public static func shift(year: Int, month: Int, by delta: Int) -> (year: Int, month: Int) {
        let index = year * 12 + (month - 1) + delta
        return (index / 12, index % 12 + 1)
    }
}

/// Plain CSV of every recorded day: `date,status` with status done or missed, oldest first.
public enum HistoryCSV {
    public static func make(history: [Day: Bool]) -> String {
        var lines = ["date,status"]
        for day in history.keys.sorted() {
            lines.append("\(day),\(history[day]! ? "done" : "missed")")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
