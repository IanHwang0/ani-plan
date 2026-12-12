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
    @AppStorage(PetArtStyle.key) private var petStyleRaw = PetArtStyle.default.rawValue

    private var doneCount: Int { store.items.filter(\.done).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            recentDots
            deadlineLine
            if let error = store.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Hum.alarm)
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
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(store.items.enumerated()), id: \.offset) { index, item in
                    row(index: index, item: item)
                }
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
            sill
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .fontDesign(.rounded)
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
            .font(.system(size: 11, weight: urgent ? .medium : .regular).monospacedDigit())
            .foregroundStyle(urgent ? Hum.alarm : Hum.ink3)
            .help("Time until the day resets. Finish the list before then to keep the streak.")
        }
    }

    /// The last seven days as a row of paw stamps over weekday initials, after the week strip in
    /// Streaks and Duolingo. Done days get the pear stamp; today is an open ring until it's done.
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
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(insetColor))
    }

    private func isToday(_ mark: DayMark) -> Bool {
        if case .today = mark.state { true } else { false }
    }

    private func dot(_ mark: DayMark) -> some View {
        let size: CGFloat = 16
        let isYesterday = store.day.map { mark.day == $0.adding(days: -1) } ?? false
        let shape = Group {
            switch mark.state {
            case .done, .today(done: true):
                PawCheck(done: true, size: size)
            case .missed:
                Circle().fill(Hum.ink3.opacity(0.28)).frame(width: 6, height: 6)
            case .noRecord:
                Circle().strokeBorder(Hum.ink3.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                    .frame(width: 10, height: 10)
            case .today:
                Circle().strokeBorder(Hum.ink, lineWidth: 1.5)
            }
        }
        .frame(width: size, height: size)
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

    private static func date(_ day: Day) -> Date {
        Calendar.current.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? Date()
    }

    private static let initialFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEEEE"
        return f
    }()

    private static let headerFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEE, MMM d"
        return f
    }()

    private static func initial(_ day: Day) -> String { initialFormat.string(from: date(day)) }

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
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Hum.ink)
                if let day = store.day {
                    Text(Self.headerFormat.string(from: Self.date(day)))
                        .font(.system(size: 11))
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
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(panel.pinned ? "Unpin: hide at the right edge" : "Pin: keep the panel open")
            streakBadge
        }
    }

    /// The streak as a stamped card: a paw and the day count, best and rest days underneath.
    private var streakBadge: some View {
        VStack(alignment: .trailing, spacing: 2) {
            HStack(spacing: 5) {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .rotationEffect(.degrees(-14))
                Text("\(store.current)")
                    .font(.system(size: 20, weight: .semibold).monospacedDigit())
                    .contentTransition(.numericText())
                    .animation(Hum.spring, value: store.current)
            }
            .foregroundStyle(Hum.ink)
            HStack(spacing: 4) {
                Text("best \(store.best)")
                if store.restDays > 0 {
                    Image(systemName: "bed.double")
                    Text("\(store.restDays)")
                }
            }
            .font(.system(size: 10).monospacedDigit())
            .foregroundStyle(Hum.ink3)
            .help(store.restDays > 0
                  ? "Rest day saved: miss one day and your streak stays"
                  : "Finish 7 days to save a rest day")
        }
        .help("Days in a row with every item done")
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
                        .font(.system(size: 12, weight: .medium))
                    Spacer(minLength: 0)
                    Text("\(store.weekly.filter(\.done).count) of \(store.weekly.count)")
                        .font(.system(size: 11).monospacedDigit())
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
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                PawCheck(done: item.done, size: small ? 14 : 18)
                    .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + (small ? 4 : 5) }
                Text(item.text)
                    .font(.system(size: small ? 12 : 14))
                    .strikethrough(item.done, color: Hum.ink3)
                    .foregroundStyle(item.done ? Hum.ink3 : (small ? Hum.ink2 : Hum.ink))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.vertical, small ? 2 : 4)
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
            .padding(.horizontal, -16)
            .padding(.top, -4)
            .accessibilityHidden(true)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Text(store.items.isEmpty ? "No items yet" : "\(doneCount) of \(store.items.count) done")
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(Hum.ink3)
                .contentTransition(.numericText())
            Spacer()
            Button { adding.toggle() } label: { Image(systemName: "plus") }
                .help("Add a daily item")
            Button(action: showHistory) { Image(systemName: "calendar") }
                .help("Month history and CSV export")
            Button { store.openGoals() } label: { Image(systemName: "doc.text") }
                .help("Open \(store.goalsPath)")
            Menu {
                Section("Pet") { PetMenuItems() }
                Picker("Art style", selection: $petStyleRaw) {
                    ForEach(PetArtStyle.allCases, id: \.rawValue) { Text($0.label).tag($0.rawValue) }
                }
                Picker("Background", selection: $themeRaw) {
                    ForEach(AppTheme.allCases, id: \.rawValue) { Text($0.label).tag($0.rawValue) }
                }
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
        .font(.system(size: 12))
        .foregroundStyle(Hum.ink2)
    }
}

