import AppKit
import StreakCore
import SwiftUI

/// The month calendar, on the planner's paper. Opened from the planner's calendar button and the
/// gear menu.
@MainActor
final class HistoryWindow {
    private var window: NSWindow?
    private let store: WidgetStore

    init(store: WidgetStore) {
        self.store = store
    }

    func show() {
        if window == nil {
            let host = NSHostingView(rootView: HistoryView(store: store))
            let w = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize),
                             styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.title = "Streak history"
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.backgroundColor = NSColor(Hum.paper)
            w.isReleasedWhenClosed = false
            w.contentView = host
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct HistoryView: View {
    @ObservedObject var store: WidgetStore
    @State private var shown: (year: Int, month: Int)?

    private var today: Day { store.day ?? Day(year: 2000, month: 1, day: 1) }
    private var ym: (year: Int, month: Int) { shown ?? (today.year, today.month) }
    private var month: MonthHistory {
        MonthHistory.build(year: ym.year, month: ym.month, history: store.history, today: today)
    }
    private var atLatest: Bool { ym.year * 12 + ym.month >= today.year * 12 + today.month }

    private static let cell: CGFloat = 34
    private static let rowHeight: CGFloat = 38
    private static let gap: CGFloat = 4
    private static let weekdays = ["M", "T", "W", "T", "F", "S", "S"]
    /// Month names in English, like the rest of the app.
    private static let monthNames: [String] = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.standaloneMonthSymbols
    }()

    var body: some View {
        let m = month
        VStack(alignment: .leading, spacing: 14) {
            header(m)
            grid(m)
            Rectangle().fill(Hum.rule).frame(height: 1)
            footer(m)
        }
        .padding(.horizontal, 22)
        .padding(.top, 4)
        .padding(.bottom, 20)
        .foregroundStyle(Hum.ink)
        .fontDesign(.rounded)
        .fixedSize()
    }

    // MARK: Parts

    private func header(_ m: MonthHistory) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Streak history")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Hum.ink3)
                Text(verbatim: "\(Self.monthNames[m.month - 1]) \(m.year)")
                    .font(.system(size: 20, weight: .semibold))
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 0)
            RoundButton(symbol: "chevron.left", help: "Previous month") { move(-1) }
            RoundButton(symbol: "chevron.right", help: "Next month") { move(1) }
                .disabled(atLatest)
                .opacity(atLatest ? 0.35 : 1)
        }
    }

    private func grid(_ m: MonthHistory) -> some View {
        let columns = Array(repeating: GridItem(.fixed(Self.cell), spacing: Self.gap), count: 7)
        // Always six rows, so the window keeps its size from month to month.
        let trailing = 42 - m.leadingBlanks - m.days.count
        return LazyVGrid(columns: columns, spacing: 2) {
            ForEach(Self.weekdays.indices, id: \.self) { i in
                Text(Self.weekdays[i])
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Hum.ink3)
                    .frame(height: 16)
            }
            ForEach(0..<m.leadingBlanks, id: \.self) { _ in Color.clear.frame(height: Self.rowHeight) }
            ForEach(m.days, id: \.day) { dayCell($0) }
            ForEach(0..<max(0, trailing), id: \.self) { _ in Color.clear.frame(height: Self.rowHeight) }
        }
    }

    /// The date over the same stamp the planner's week strip uses: a pear check when done, a small
    /// dot when missed, a dashed ring with no record, an ink ring for today. Days still to come get
    /// only their date.
    private func dayCell(_ mark: DayMark) -> some View {
        let isToday: Bool = { if case .today = mark.state { true } else { false } }()
        let future = mark.day > today
        return VStack(spacing: 2) {
            Text("\(mark.day.day)")
                .font(.system(size: 11, weight: isToday ? .bold : .regular).monospacedDigit())
                .foregroundStyle(future ? Hum.ink3.opacity(0.6) : (isToday ? Hum.ink : Hum.ink2))
            if future {
                Color.clear.frame(width: 17, height: 17)
            } else {
                DayStamp(state: mark.state, size: 17)
            }
        }
        .frame(width: Self.cell, height: Self.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isToday ? Hum.card : Color.clear)
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isToday ? Hum.rule : Color.clear, lineWidth: 1))
        )
        .help(label(mark))
    }

    private func footer(_ m: MonthHistory) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(summary(m))
                .font(.system(size: 13))
                .foregroundStyle(Hum.ink2)
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.best > 0 ? AnyShapeStyle(Hum.flame) : AnyShapeStyle(Hum.ink3.opacity(0.55)))
                    Text("Best streak \(store.best)")
                        .font(.system(size: 13, weight: .medium).monospacedDigit())
                }
                .help("Most days in a row with every item done")
                Spacer(minLength: 12)
                Button { store.exportCSV() } label: {
                    Label("Export CSV…", systemImage: "square.and.arrow.up")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Hum.ink)
                        .fixedSize()
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .stock(15)
                        .contentShape(Capsule())
                }
                .buttonStyle(PressDown())
                .help("Save every recorded day as a CSV file")
            }
        }
    }

    // MARK: Logic

    private func move(_ delta: Int) {
        withAnimation(Hum.spring) {
            shown = MonthHistory.shift(year: ym.year, month: ym.month, by: delta)
        }
    }

    private func summary(_ m: MonthHistory) -> String {
        guard let rate = m.rate else { return "No finished days this month" }
        return "\(m.doneCount) of \(m.countedDays) days done (\(Int((rate * 100).rounded()))%)"
    }

    private func label(_ mark: DayMark) -> String {
        switch mark.state {
        case .done: "Done"
        case .missed: "Missed"
        case .noRecord: mark.day > today ? "Still to come" : "No record"
        case .today(let done): done ? "Today, done" : "Today"
        }
    }
}

/// A small round card button: the month arrows.
struct RoundButton: View {
    var symbol: String
    var help: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Hum.ink2)
                .frame(width: 30, height: 30)
                .stock(15)
                .contentShape(Circle())
        }
        .buttonStyle(PressDown())
        .help(help)
    }
}
