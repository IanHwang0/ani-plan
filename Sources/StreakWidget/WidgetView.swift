import StreakCore
import SwiftUI

struct WidgetView: View {
    @ObservedObject var store: WidgetStore
    @ObservedObject var panel: PanelState
    var showHistory: () -> Void = {}
    @State private var newItem = ""
    @State private var adding = false
    @FocusState private var fieldFocused: Bool
    @AppStorage("weeklyExpanded") private var weeklyExpanded = true

    private var doneCount: Int { store.items.filter(\.done).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            recentDots
            deadlineLine
            if let error = store.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if store.needsDailyBlock {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(URL(fileURLWithPath: store.goalsPath).lastPathComponent) has no daily list yet.")
                        .font(.caption)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Add a daily list to it") { store.addDailyBlock() }
                        .controlSize(.small)
                }
            }
            ForEach(Array(store.items.enumerated()), id: \.offset) { index, item in
                row(index: index, item: item)
            }
            if adding {
                TextField("New daily item", text: $newItem)
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)
                    .focused($fieldFocused)
                    .onAppear {
                        // The panel turns key a moment after `adding` flips; focus after that.
                        DispatchQueue.main.async { fieldFocused = true }
                    }
                    .onSubmit {
                        store.add(newItem)
                        newItem = ""
                        adding = false
                    }
                    .onExitCommand { adding = false; newItem = "" }
            }
            weeklySection
            footer
        }
        .padding(14)
        .frame(width: 280, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(riskColor ?? .clear, lineWidth: 2)
                .animation(.easeInOut(duration: 0.4), value: riskColor)
        )
        .fixedSize(horizontal: false, vertical: true)
        .background(GeometryReader { proxy in
            Color.clear
                .onAppear { panel.contentSize = proxy.size }
                .onChange(of: proxy.size) { _, size in panel.contentSize = size }
        })
        .frame(maxHeight: .infinity, alignment: .top)
        .onChange(of: adding) { _, value in panel.editing = value }
        .onChange(of: panel.editing) { _, value in
            if !value && adding { adding = false; newItem = "" }
        }
    }

    /// Orange within 4 hours of the reset, red within 1 hour, while items are still open.
    private var riskColor: Color? {
        switch store.risk {
        case .warning: .orange
        case .urgent: .red
        case .safe, .open: nil
        }
    }

    @ViewBuilder
    private var deadlineLine: some View {
        if let remaining = store.risk.remaining {
            HStack(spacing: 4) {
                Image(systemName: "hourglass")
                Text("\(Deadline.format(remaining)) left to keep the streak")
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(riskColor ?? .secondary)
            .help("Time until the day resets")
        }
    }

    private var recentDots: some View {
        HStack(spacing: 6) {
            ForEach(store.recent, id: \.day) { mark in
                dot(mark)
            }
            Spacer(minLength: 0)
            Text("last 7 days")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func dot(_ mark: DayMark) -> some View {
        let size: CGFloat = 10
        let isYesterday = store.day.map { mark.day == $0.adding(days: -1) } ?? false
        let shape = Group {
            switch mark.state {
            case .done:
                Circle().fill(Color.green)
            case .missed:
                Circle().fill(Color.red.opacity(0.55))
            case .noRecord:
                Circle().strokeBorder(Color.secondary.opacity(0.5), lineWidth: 1)
            case .today(let done):
                Circle()
                    .fill(done ? Color.green : Color.clear)
                    .overlay(Circle().strokeBorder(done ? Color.green : Color.primary.opacity(0.7), lineWidth: 1.5))
            }
        }
        .frame(width: size, height: size)
        .help(Self.dotHelp(mark) + (isYesterday ? " — click to change" : ""))

        return Group {
            if isYesterday {
                Button { store.toggleYesterday() } label: {
                    shape.padding(3).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(-3)
            } else {
                shape
            }
        }
    }

    private static func dotHelp(_ mark: DayMark) -> String {
        switch mark.state {
        case .done: "\(mark.day): all done"
        case .missed: "\(mark.day): missed"
        case .noRecord: "\(mark.day): no record"
        case .today(let done): "\(mark.day) (today): " + (done ? "all done" : "in progress")
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Today")
                    .font(.headline)
                if let day = store.day {
                    Text(day.description)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button { panel.pinned.toggle() } label: {
                Image(systemName: panel.pinned ? "pin.fill" : "pin")
                    .rotationEffect(.degrees(45))
                    .foregroundStyle(panel.pinned ? Color.orange : Color.secondary)
            }
            .buttonStyle(.plain)
            .help(panel.pinned ? "Unpin: hide at the right edge" : "Pin: keep the panel open")
            VStack(alignment: .trailing, spacing: 1) {
                Text("🔥 \(store.current)")
                    .font(.title3.weight(.semibold).monospacedDigit())
                Text("best \(store.best)" + (store.restDays > 0 ? " · 🛌\(store.restDays)" : ""))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .help(store.restDays > 0
                          ? "Rest day saved: miss one day and your streak stays"
                          : "Finish 7 days to save a rest day")
            }
            .help("Days in a row with every item done")
        }
    }

    /// The `## 이번 주` list: smaller, collapsible, and separate from the streak.
    @ViewBuilder
    private var weeklySection: some View {
        if !store.weekly.isEmpty {
            Divider().opacity(0.5)
            Button { weeklyExpanded.toggle() } label: {
                HStack(spacing: 4) {
                    Image(systemName: weeklyExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption2.weight(.semibold))
                    Text("This week")
                        .font(.caption.weight(.semibold))
                    Spacer(minLength: 0)
                    Text("\(store.weekly.filter(\.done).count)/\(store.weekly.count)")
                        .font(.caption.monospacedDigit())
                }
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Items under \"이번 주\" in GOALS.md. They don't count toward the streak.")
            if weeklyExpanded {
                ForEach(Array(store.weekly.enumerated()), id: \.offset) { index, item in
                    row(item: item, small: true) { store.toggleWeekly(index) }
                }
            }
        }
    }

    private func row(index: Int, item: DailyItem) -> some View {
        row(item: item, small: false) { store.toggle(index) }
            .contextMenu {
                Button("Remove item", role: .destructive) { store.remove(index) }
            }
    }

    private func row(item: DailyItem, small: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.done ? Color.green : Color.secondary)
                    .font(small ? .callout : .body)
                Text(item.text)
                    .font(small ? .caption : .callout)
                    .strikethrough(item.done, color: .secondary)
                    .foregroundStyle(item.done ? .secondary : .primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Text("\(doneCount)/\(store.items.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Spacer()
            Button { adding.toggle() } label: { Image(systemName: "plus") }
                .help("Add a daily item")
            Button(action: showHistory) { Image(systemName: "calendar") }
                .help("Month history and CSV export")
            Button { store.openGoals() } label: { Image(systemName: "doc.text") }
                .help("Open \(store.goalsPath)")
            Menu {
                Section("Pet") { PetMenuItems() }
                Section("List file") {
                    Button("Use another Markdown file…") { store.chooseGoalsFile() }
                    Button("Show in Finder") { store.revealGoals() }
                }
                Button("Welcome tour…") { (NSApp.delegate as? AppDelegate)?.showOnboarding() }
            } label: { Image(systemName: "gearshape") }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Settings")
            Button { NSApp.terminate(nil) } label: { Image(systemName: "xmark") }
                .help("Quit")
        }
        .buttonStyle(.borderless)
        .font(.caption)
    }
}

