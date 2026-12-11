import AppKit
import StreakCore
import SwiftUI

/// A normal small window with the month calendar. Opened from the widget's calendar button.
@MainActor
final class HistoryWindow {
    private var window: NSWindow?
    private let store: WidgetStore

    init(store: WidgetStore) {
        self.store = store
    }

    func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 330),
                             styleMask: [.titled, .closable, .miniaturizable],
                             backing: .buffered, defer: false)
            w.title = "Streak history"
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: HistoryView(store: store))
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
    private let columns = Array(repeating: GridItem(.fixed(32), spacing: 4), count: 7)

    var body: some View {
        let m = month
        VStack(spacing: 12) {
            HStack {
                Button { move(-1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(verbatim: String(format: "%04d-%02d", m.year, m.month))
                    .font(.headline.monospacedDigit())
                Spacer()
                Button { move(1) } label: { Image(systemName: "chevron.right") }
                    .disabled(ym.year * 12 + ym.month >= today.year * 12 + today.month)
            }
            .buttonStyle(.borderless)

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(["M", "T", "W", "T", "F", "S", "S"].indices, id: \.self) { i in
                    Text(["M", "T", "W", "T", "F", "S", "S"][i])
                        .font(.caption2).foregroundStyle(.secondary)
                }
                ForEach(0..<m.leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 32) }
                ForEach(m.days, id: \.day) { cell($0) }
            }

            Text(summary(m))
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack {
                Text("Best streak: \(store.best)")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Export CSV…") { store.exportCSV() }
            }
        }
        .padding(16)
        .frame(width: 300)
    }

    private func move(_ delta: Int) {
        shown = MonthHistory.shift(year: ym.year, month: ym.month, by: delta)
    }

    private func summary(_ m: MonthHistory) -> String {
        guard let rate = m.rate else { return "No finished days this month" }
        return "\(m.doneCount) of \(m.countedDays) days done (\(Int((rate * 100).rounded()))%)"
    }

    private func cell(_ mark: DayMark) -> some View {
        let fill: Color
        let ring: Color?
        switch mark.state {
        case .done: fill = .green; ring = nil
        case .missed: fill = .red.opacity(0.45); ring = nil
        case .noRecord: fill = .clear; ring = .secondary.opacity(0.35)
        case .today(let done): fill = done ? .green : .clear; ring = .primary.opacity(0.8)
        }
        return Text("\(mark.day.day)")
            .font(.caption.monospacedDigit())
            .frame(width: 32, height: 32)
            .background(Circle().fill(fill))
            .overlay(Circle().strokeBorder(ring ?? .clear, lineWidth: 1.2))
    }
}
