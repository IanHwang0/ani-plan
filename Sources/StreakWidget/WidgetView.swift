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
    @AppStorage(AppTheme.key) private var themeRaw = AppTheme.paper.rawValue

    private var doneCount: Int { store.items.filter(\.done).count }

    var body: some View {
        VStack(alignment: .leading, spacing: PlannerMetrics.spacing) {
            header
            recentDots
            deadlineLine
            if let error = store.error {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Hum.alarm)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if store.needsDailyBlock {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(URL(fileURLWithPath: store.goalsPath).lastPathComponent) has no daily list yet.")
                        .font(.system(size: 11))
                        .foregroundStyle(Hum.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                    Button { store.addDailyBlock() } label: {
                        Text("Add a daily list to it")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Hum.ink)
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .stock(12)
                    }
                    .buttonStyle(PressDown())
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(store.items.enumerated()), id: \.offset) { index, item in
                    row(index: index, item: item)
                }
            }
            if store.items.isEmpty, !adding, !store.needsDailyBlock {
                // An empty list says how to start instead of showing nothing.
                Button { adding = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.system(size: 9, weight: .semibold))
                            .frame(width: PlannerMetrics.checkSize, height: PlannerMetrics.checkSize)
                            .overlay(Circle().strokeBorder(Hum.ink3, style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2])))
                        Text("Add your first daily item")
                            .font(.system(size: PlannerMetrics.itemSize))
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(Hum.ink3)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if adding {
                // The new item drawn as the row it will become: an empty check and the text.
                HStack(spacing: 8) {
                    CheckMark(done: false, size: PlannerMetrics.checkSize)
                    TextField("New daily item", text: $newItem)
                        .textFieldStyle(.plain)
                        .font(.system(size: PlannerMetrics.itemSize))
                        .foregroundStyle(Hum.ink)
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
                .padding(.horizontal, 7)
                .frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(insetColor))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(fieldFocused ? Hum.ink3 : ruleColor, lineWidth: 1))
                .padding(.horizontal, -7)
            }
            weeklySection
            footer
            sill
        }
        .padding(.horizontal, PlannerMetrics.padding)
        .padding(.top, PlannerMetrics.topPadding)
        .fontDesign(.rounded)
        .frame(width: PlannerMetrics.width, alignment: .leading)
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

    /// Glass keeps its warning ring (orange within 4 hours, red within 1). The sheets are calmer, after
    /// Finch and Things: no glowing edge, only the deadline line turns red in the last hour.
    private var riskColor: Color? {
        switch store.risk {
        case .warning: isSheet ? nil : .orange
        case .urgent: isSheet ? nil : .red
        case .safe, .open: nil
        }
    }

    private var background: PlannerBackground { PlannerBackground(stored: themeRaw) }

    /// Every background but glass is an opaque sheet with its own printed colours.
    private var isSheet: Bool { !background.isGlass }

    /// Hairlines: the sheet's printed rule, or a faint primary line on glass.
    private var ruleColor: Color { background.colors.map { Hum.dynamic($0.rule) } ?? Color.primary.opacity(0.12) }

    /// The deeper inset under the week strip and the sill.
    private var insetColor: Color { background.colors.map { Hum.dynamic($0.deep) } ?? Color.primary.opacity(0.05) }

    @ViewBuilder
    private var deadlineLine: some View {
        if let remaining = store.risk.remaining {
            let urgent = if case .urgent = store.risk { true } else { false }
            HStack(spacing: 5) {
                Image(systemName: "hourglass")
                Text("\(Deadline.format(remaining)) left today")
            }
            .font(.system(size: 10.5, weight: urgent ? .medium : .regular).monospacedDigit())
            .foregroundStyle(urgent ? Hum.alarm : Hum.ink3)
            .help("Time until the day resets. Finish the list before then to keep the streak.")
        }
    }

    /// The last seven days as a row of checks over weekday initials, after the week strip in
    /// Streaks and Duolingo. Done days get the pear check; today is an open ring until it's done.
    private var recentDots: some View {
        HStack(spacing: 0) {
            ForEach(store.recent, id: \.day) { mark in
                VStack(spacing: 3) {
                    dot(mark)
                    Text(Self.initial(mark.day))
                        .font(.system(size: 9, weight: isToday(mark) ? .semibold : .regular))
                        .foregroundStyle(isToday(mark) ? Hum.ink : Hum.ink3)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(insetColor))
    }

    private func isToday(_ mark: DayMark) -> Bool {
        if case .today = mark.state { true } else { false }
    }

    private func dot(_ mark: DayMark) -> some View {
        let isYesterday = store.day.map { mark.day == $0.adding(days: -1) } ?? false
        let shape = DayStamp(state: mark.state)
            .help(Self.dotHelp(mark) + (isYesterday ? ". Click to change." : ""))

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

    static func date(_ day: Day) -> Date {
        Calendar.current.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? Date()
    }

    private static let initialFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEEEE"
        return f
    }()

    static let headerFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEE, MMM d"
        return f
    }()

    static func initial(_ day: Day) -> String { initialFormat.string(from: date(day)) }

    private static func dotHelp(_ mark: DayMark) -> String {
        let name = headerFormat.string(from: date(mark.day))
        return switch mark.state {
        case .done: "\(name): all done"
        case .missed: "\(name): missed"
        case .noRecord: "\(name): no record"
        case .today(let done): "Today: " + (done ? "all done" : "in progress")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Today")
                    .font(.system(size: PlannerMetrics.titleSize, weight: .semibold))
                    .foregroundStyle(Hum.ink)
                if let day = store.day {
                    Text(Self.headerFormat.string(from: Self.date(day)))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Hum.ink3)
                        .help(day.description)
                }
            }
            Spacer()
            Button { panel.pinned.toggle() } label: {
                Image(systemName: panel.pinned ? "pin.fill" : "pin")
                    .font(.system(size: 12))
                    .rotationEffect(.degrees(45))
                    .foregroundStyle(panel.pinned ? Hum.ink : Hum.ink3)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(panel.pinned ? "Unpin: hide at the right edge" : "Pin: keep the panel open")
            StreakBadge(current: store.current, best: store.best, restDays: store.restDays)
        }
    }

    /// The `## 이번 주` list: smaller, collapsible, and separate from the streak.
    @ViewBuilder
    private var weeklySection: some View {
        if !store.weekly.isEmpty {
            Rectangle().fill(ruleColor).frame(height: 1)
            Button { withAnimation(Hum.spring) { weeklyExpanded.toggle() } } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .rotationEffect(.degrees(weeklyExpanded ? 90 : 0))
                    Text("This week")
                        .font(.system(size: 11.5, weight: .medium))
                    Spacer(minLength: 0)
                    Text("\(store.weekly.filter(\.done).count) of \(store.weekly.count)")
                        .font(.system(size: 10.5).monospacedDigit())
                }
                .foregroundStyle(Hum.ink2)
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
        Button { withAnimation(Hum.spring) { action() } } label: {
            ItemLine(text: item.text, done: item.done, small: small)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// The pet's own floor under the footer, so it never walks over the buttons. Finch gives its
    /// bird a room; this is the planner's windowsill.
    private var sill: some View {
        UnevenRoundedRectangle(bottomLeadingRadius: 20, bottomTrailingRadius: 20, style: .continuous)
            .fill(insetColor)
            .overlay {
                if background.hasScene {
                    SillScene(background: background)
                        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 20, bottomTrailingRadius: 20, style: .continuous))
                }
            }
            .overlay(alignment: .top) { Rectangle().fill(ruleColor).frame(height: 1) }
            .frame(height: PetController.sillHeight)
            .padding(.horizontal, -PlannerMetrics.padding)
            .padding(.top, -4)
            .accessibilityHidden(true)
    }

    private var footer: some View {
        HStack(spacing: 9) {
            Text(store.items.isEmpty ? "No items yet" : "\(doneCount) of \(store.items.count) done")
                .font(.system(size: 10.5).monospacedDigit())
                .foregroundStyle(Hum.ink3)
                .contentTransition(.numericText())
            Spacer()
            Button { adding.toggle() } label: { Image(systemName: "plus") }
                .help("Add a daily item")
            Button(action: showHistory) { Image(systemName: "calendar") }
                .help("Month history and CSV export")
            Button { store.openGoals() } label: { Image(systemName: "doc.text") }
                .help("Open \(store.goalsPath)")
            // Looks first, then the list file, then the tour. The pet's own items sit in one
            // submenu here; right-clicking the pet shows the same items directly.
            Menu {
                Menu("Pet") { PetMenuItems() }
                Button("Appearance…") { (NSApp.delegate as? AppDelegate)?.showAppearance() }
                Button("Streak history…", action: showHistory)
                Divider()
                Section("List file") {
                    Button("Choose list file…") { store.chooseGoalsFile() }
                    Button("Show list file in Finder") { store.revealGoals() }
                }
                Divider()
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
        .font(.system(size: 11.5))
        .foregroundStyle(Hum.ink2)
    }
}

