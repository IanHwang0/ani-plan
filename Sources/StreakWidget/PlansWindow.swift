import AppKit
import StreakCore
import SwiftUI

/// The bigger picture, away from the panel: plans for this month and this year with their steps,
/// one-off items planned ahead, and every routine with its days. Opened from the panel's plans
/// button and the gear menu.
@MainActor
final class PlansWindow {
    private var window: NSWindow?
    private let store: WidgetStore

    init(store: WidgetStore) {
        self.store = store
    }

    func show(_ tab: PlansTab? = nil) {
        if let tab { UserDefaults.standard.set(tab.rawValue, forKey: PlansTab.key) }
        if window == nil {
            let host = NSHostingView(rootView: PlansView(store: store))
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: PlansView.width, height: 560),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.title = "Plans"
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.backgroundColor = NSColor(Hum.paper)
            w.isReleasedWhenClosed = false
            w.contentView = host
            w.contentMinSize = NSSize(width: PlansView.width, height: 380)
            w.contentMaxSize = NSSize(width: PlansView.width, height: 2000)
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

enum PlansTab: String, CaseIterable, Identifiable {
    case month, year, upcoming, routines

    static let key = "plansTab"
    var id: String { rawValue }

    var label: String {
        switch self {
        case .month: "This month"
        case .year: "This year"
        case .upcoming: "Upcoming"
        case .routines: "Routines"
        }
    }

    var scope: PlanScope? {
        switch self {
        case .month: .month
        case .year: .year
        case .upcoming, .routines: nil
        }
    }
}

struct PlansView: View {
    static let width: CGFloat = 440

    @ObservedObject var store: WidgetStore
    @AppStorage(PlansTab.key) private var tabRaw = PlansTab.month.rawValue
    @State private var newPlan = ""
    @State private var stepFor: String?
    @State private var newStep = ""
    @FocusState private var focus: Field?

    private enum Field: Hashable { case plan, step }

    private var tab: PlansTab { PlansTab(rawValue: tabRaw) ?? .month }
    private var today: Day { store.day ?? Day(year: 2000, month: 1, day: 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            tabs
            title
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    switch tab {
                    case .month, .year: plans(tab.scope ?? .month)
                    case .upcoming: upcoming
                    case .routines: routines
                    }
                }
                .padding(.bottom, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.automatic)
            if let error = store.error {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Hum.alarm)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 10)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 34)
        .frame(width: Self.width)
        .frame(minHeight: 380, maxHeight: .infinity, alignment: .top)
        .foregroundStyle(Hum.ink)
        .fontDesign(.rounded)
        .background(Hum.paper)
        .onChange(of: tabRaw) { _, _ in stepFor = nil; newStep = "" }
    }

    // MARK: Tabs and title

    private var tabs: some View {
        HStack(spacing: 2) {
            ForEach(PlansTab.allCases) { option in
                let on = option == tab
                Button { tabRaw = option.rawValue } label: {
                    Text(option.label)
                        .font(.system(size: 12, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? Hum.ink : Hum.ink3)
                        .frame(maxWidth: .infinity)
                        .frame(height: 26)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(on ? Hum.card : Color.clear)
                            .shadow(color: .black.opacity(on ? 0.06 : 0), radius: 1, y: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Hum.paperDeep))
    }

    private static let monthFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "MMMM"
        return f
    }()

    private var title: some View {
        let (big, small): (String, String) = switch tab {
        case .month: (Self.monthFormat.string(from: WidgetView.date(today)), progress(store.monthPlans))
        case .year: (String(today.year), progress(store.yearPlans))
        case .upcoming: ("Planned ahead", store.upcoming.isEmpty ? "Nothing yet" : count(store.upcoming.count, "item"))
        case .routines: ("Every day, or some days", count(store.routines.count, "routine"))
        }
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: big)
                    .font(.system(size: 22, weight: .semibold))
                Spacer(minLength: 8)
                Text(small)
                    .font(.system(size: 11.5).monospacedDigit())
                    .foregroundStyle(Hum.ink3)
                    .contentTransition(.numericText())
            }
            if let scope = tab.scope {
                ProgressLine(fraction: fraction(scope == .month ? store.monthPlans : store.yearPlans))
            }
        }
    }

    private func count(_ n: Int, _ noun: String) -> String { "\(n) \(noun)\(n == 1 ? "" : "s")" }

    private func progress(_ plans: [BigPlan]) -> String {
        plans.isEmpty ? "No plans yet" : "\(plans.filter(\.done).count) of \(plans.count) done"
    }

    /// Plans count whole when checked; an open plan counts its finished share of steps.
    private func fraction(_ plans: [BigPlan]) -> Double {
        guard !plans.isEmpty else { return 0 }
        let parts = plans.map { plan -> Double in
            if plan.done { return 1 }
            guard !plan.steps.isEmpty else { return 0 }
            return Double(plan.steps.filter(\.item.done).count) / Double(plan.steps.count)
        }
        return parts.reduce(0, +) / Double(plans.count)
    }

    // MARK: Big plans

    @ViewBuilder
    private func plans(_ scope: PlanScope) -> some View {
        let list = scope == .month ? store.monthPlans : store.yearPlans
        if list.isEmpty {
            Hint(text: scope == .month
                 ? "What do you want done by the end of the month? Add one or two plans, then break them into steps."
                 : "What do you want to have done by the end of the year? Big goals go here; small steps make them doable.")
        }
        ForEach(list, id: \.line) { plan in planCard(plan) }
        addField(scope == .month ? "New plan for this month" : "New plan for this year",
                 text: $newPlan, field: .plan) {
            store.addPlan(newPlan, scope: scope)
            newPlan = ""
        }
    }

    private func planCard(_ plan: BigPlan) -> some View {
        let key = "\(plan.line):\(plan.text)"
        let doneSteps = plan.steps.filter(\.item.done).count
        return VStack(alignment: .leading, spacing: 2) {
            HoverRow(help: "Remove this plan and its steps", remove: {
                store.remove(line: plan.line, text: plan.text)
            }) {
                Button {
                    withAnimation(Hum.spring) { store.setDone(!plan.done, line: plan.line, text: plan.text) }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        ItemLine(text: plan.text, done: plan.done)
                        if !plan.steps.isEmpty {
                            Text("\(doneSteps)/\(plan.steps.count)")
                                .font(.system(size: 11).monospacedDigit())
                                .foregroundStyle(Hum.ink3)
                                .padding(.leading, 6)
                                .help("\(doneSteps) of \(plan.steps.count) steps done")
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            ForEach(plan.steps, id: \.line) { step in
                HoverRow(help: "Remove this step", remove: {
                    store.remove(line: step.line, text: step.item.text)
                }) {
                    Button {
                        withAnimation(Hum.spring) { store.setDone(!step.item.done, line: step.line, text: step.item.text) }
                    } label: {
                        ItemLine(text: step.item.text, done: step.item.done, small: true)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.leading, 24)
            }
            if stepFor == key {
                addField("New step", text: $newStep, field: .step, small: true) {
                    store.addStep(newStep, to: plan)
                    newStep = ""
                    stepFor = nil
                }
                .padding(.leading, 24)
                .onExitCommand { stepFor = nil; newStep = "" }
            } else {
                Button {
                    newStep = ""
                    stepFor = key
                    DispatchQueue.main.async { focus = .step }
                } label: {
                    Label("Add a step", systemImage: "plus")
                        .font(.system(size: 11))
                        .foregroundStyle(Hum.ink3)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.leading, 24)
                .padding(.top, 2)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Hum.card))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Hum.rule, lineWidth: 1))
    }

    private func addField(_ placeholder: String, text: Binding<String>, field: Field, small: Bool = false,
                          submit: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "plus")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Hum.ink3)
                .frame(width: small ? PlannerMetrics.smallCheckSize : PlannerMetrics.checkSize,
                       height: small ? PlannerMetrics.smallCheckSize : PlannerMetrics.checkSize)
                .overlay(Circle().strokeBorder(Hum.ink3, style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2])))
            TextField(placeholder, text: text)
                .textFieldStyle(.plain)
                .font(.system(size: small ? PlannerMetrics.smallItemSize : PlannerMetrics.itemSize))
                .focused($focus, equals: field)
                .onSubmit {
                    guard !text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                    withAnimation(Hum.spring) { submit() }
                }
        }
        .padding(.horizontal, small ? 0 : 12)
        .padding(.vertical, small ? 3 : 9)
        .background {
            if !small {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Hum.rule, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
    }

    // MARK: Upcoming

    private static let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEEE, MMM d"
        return f
    }()

    private func dayLabel(_ day: Day) -> String {
        Self.dayFormat.string(from: WidgetView.date(day))
    }

    @ViewBuilder
    private var upcoming: some View {
        let groups = Dictionary(grouping: store.upcoming, by: \.item.date)
        if store.upcoming.isEmpty {
            Hint(text: "One-off things for later: a deadline, a call, a birthday. They show up in the panel on their day; if they aren't done, they move on to the next day.")
        }
        ForEach(groups.keys.sorted(), id: \.self) { day in
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(dayLabel(day))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Hum.ink2)
                    Spacer()
                    Text(Self.relative(today.days(until: day)))
                        .font(.system(size: 10.5).monospacedDigit())
                        .foregroundStyle(Hum.ink3)
                }
                .padding(.bottom, 2)
                ForEach(groups[day] ?? [], id: \.line) { entry in
                    HoverRow(help: "Remove this item", remove: {
                        store.remove(line: entry.line, text: entry.item.text)
                    }) {
                        Button {
                            withAnimation(Hum.spring) { store.setDone(!entry.item.done, line: entry.line, text: entry.item.text) }
                        } label: {
                            ItemLine(text: entry.item.text, done: entry.item.done)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Hum.card))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Hum.rule, lineWidth: 1))
        }
        AddItemRow(store: store, insetColor: Hum.card, ruleColor: Hum.rule,
                   whenKey: "plansAddWhen", defaultWhen: .onDate, onDone: {})
            .padding(.horizontal, 7)
            .padding(.top, 4)
    }

    private static func relative(_ days: Int) -> String {
        switch days {
        case ..<1: "today"
        case 1: "tomorrow"
        case 2..<14: "in \(days) days"
        default: "in \(days / 7) weeks"
        }
    }

    // MARK: Routines

    @ViewBuilder
    private var routines: some View {
        if store.routines.isEmpty {
            Hint(text: "Routines come back every day, unchecked. Finishing all of the day's routines keeps the streak going.")
        } else {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(store.routines, id: \.line) { routine in
                    let due = routine.item.isDue(on: today)
                    HoverRow(help: "Remove this routine", remove: {
                        store.remove(line: routine.line, text: routine.item.text)
                    }) {
                        ItemLine(text: routine.item.text, done: due && routine.item.done, repeats: true,
                                 note: Self.routineNote(routine.item, due: due))
                            .opacity(due ? 1 : 0.6)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Hum.card))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Hum.rule, lineWidth: 1))
        }
        AddItemRow(store: store, insetColor: Hum.card, ruleColor: Hum.rule,
                   whenKey: "routinesAddWhen", defaultWhen: .everyDay, onDone: {})
            .padding(.horizontal, 7)
            .padding(.top, 4)
    }

    private static func routineNote(_ item: DailyItem, due: Bool) -> String {
        let days = item.weekdays.map(Weekdays.short) ?? "Every day"
        return due ? days : days + ", off today"
    }
}

/// A row with a remove button that shows on hover (and always to VoiceOver).
private struct HoverRow<Content: View>: View {
    var help: String
    var remove: () -> Void
    @ViewBuilder var content: Content
    @State private var hovering = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            content
            Button(action: remove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Hum.ink3)
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(hovering ? 1 : 0)
            .help(help)
            .accessibilityLabel(help)
        }
        .onHover { hovering = $0 }
        .contextMenu { Button("Remove", role: .destructive, action: remove) }
    }
}

/// A quiet sentence for an empty page.
private struct Hint: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(Hum.ink3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 6)
    }
}

/// A thin bar for how far the period's plans have come.
private struct ProgressLine: View {
    var fraction: Double

    var body: some View {
        Capsule()
            .fill(Hum.paperDeep)
            .frame(height: 4)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Hum.ink2)
                        .frame(width: proxy.size.width * min(max(fraction, 0), 1))
                        .animation(.easeOut(duration: 0.3), value: fraction)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Progress")
            .accessibilityValue("\(Int((fraction * 100).rounded())) percent")
    }
}
