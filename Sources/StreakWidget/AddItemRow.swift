import StreakCore
import SwiftUI

/// When a new item is for.
enum AddWhen: String, CaseIterable, Identifiable {
    case today, onDate, everyDay, someDays

    var id: String { rawValue }

    var label: String {
        switch self {
        case .today: "Today"
        case .onDate: "On a date"
        case .everyDay: "Every day"
        case .someDays: "Some days"
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .onDate: "calendar"
        case .everyDay, .someDays: "repeat"
        }
    }
}

/// The add field under the list: type or say the item, then pick when it is for.
/// One-off items go to today or a chosen date; routines repeat every day or on chosen weekdays.
struct AddItemRow: View {
    @ObservedObject var store: WidgetStore
    var insetColor: Color
    var ruleColor: Color
    var onDone: () -> Void

    @StateObject private var voice = VoiceInput()
    @State private var text = ""
    @AppStorage private var whenRaw: String
    @State private var date = Date()
    @State private var days: Set<Int> = []
    @FocusState private var focused: Bool

    /// `whenKey` keeps each place's last choice apart: the panel starts on Today, the Plans
    /// window's Upcoming page on a date.
    init(store: WidgetStore, insetColor: Color, ruleColor: Color,
         whenKey: String = "addWhen", defaultWhen: AddWhen = .today, onDone: @escaping () -> Void) {
        self.store = store
        self.insetColor = insetColor
        self.ruleColor = ruleColor
        self.onDone = onDone
        _whenRaw = AppStorage(wrappedValue: defaultWhen.rawValue, whenKey)
    }

    private var when: AddWhen { AddWhen(rawValue: whenRaw) ?? .today }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            field
            HStack(spacing: 6) {
                whenMenu
                if when == .onDate { datePicker }
                Spacer(minLength: 0)
                Button(action: submit) {
                    Text("Add")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Hum.ink)
                        .padding(.horizontal, 10)
                        .frame(height: 22)
                        .stock(11)
                }
                .buttonStyle(PressDown())
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .help("Add (Return)")
            }
            if when == .someDays { weekdayPicker }
            if case .failed(let message) = voice.phase {
                Text(message)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Hum.alarm)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: voice.text) { _, heard in
            if !heard.isEmpty { text = heard }
        }
        .onDisappear { voice.stop() }
    }

    /// The new item drawn as the row it will become: an empty check, the text and the microphone.
    private var field: some View {
        HStack(spacing: 8) {
            CheckMark(done: false, size: PlannerMetrics.checkSize)
            TextField(voice.phase == .listening ? "Listening…" : placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: PlannerMetrics.itemSize))
                .foregroundStyle(Hum.ink)
                .focused($focused)
                .onAppear {
                    // The panel turns key a moment after the row appears; focus after that.
                    DispatchQueue.main.async { focused = true }
                }
                .onSubmit(submit)
                .onExitCommand { voice.stop(); text = ""; onDone() }
            Button { voice.toggle() } label: {
                Image(systemName: voice.isActive ? "mic.fill" : "mic")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(voice.isActive ? Hum.alarm : Hum.ink3)
                    .symbolEffect(.pulse, isActive: voice.phase == .listening)
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(voice.isActive ? "Stop listening" : "Say the item. It is recognized on this Mac and the audio is not kept.")
            .accessibilityLabel(voice.isActive ? "Stop voice input" : "Voice input")
        }
        .padding(.horizontal, 7)
        .frame(minHeight: 28)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(insetColor))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
            .strokeBorder(focused || voice.isActive ? Hum.ink3 : ruleColor, lineWidth: 1))
        .padding(.horizontal, -7)
    }

    private var placeholder: String {
        switch when {
        case .today, .onDate: "New item"
        case .everyDay, .someDays: "New routine"
        }
    }

    private var whenMenu: some View {
        Menu {
            Section("Once") {
                ForEach([AddWhen.today, .onDate]) { option in
                    Button { whenRaw = option.rawValue } label: { Label(option.label, systemImage: option.symbol) }
                }
            }
            Section("Repeats") {
                ForEach([AddWhen.everyDay, .someDays]) { option in
                    Button { whenRaw = option.rawValue } label: { Label(option.label, systemImage: option.symbol) }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: when.symbol)
                Text(when.label)
                Image(systemName: "chevron.down").font(.system(size: 7, weight: .bold))
            }
            .font(.system(size: 11))
            .foregroundStyle(Hum.ink2)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Once: today or a date of your choice. Repeats: every day, or only on some weekdays; these count for the streak.")
    }

    private var firstDay: Date {
        store.day.map(WidgetView.date) ?? Date()
    }

    private var datePicker: some View {
        DatePicker("Date", selection: $date, in: firstDay..., displayedComponents: .date)
            .labelsHidden()
            .datePickerStyle(.field)
            .font(.system(size: 11))
            .fixedSize()
            .onAppear { if date < firstDay { date = firstDay } }
    }

    private static let weekdayLetters = ["S", "M", "T", "W", "T", "F", "S"]

    /// Seven day buttons, Monday first; none picked means every day.
    private var weekdayPicker: some View {
        HStack(spacing: 4) {
            ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { weekday in
                let on = days.contains(weekday)
                Button {
                    if on { days.remove(weekday) } else { days.insert(weekday) }
                } label: {
                    Text(Self.weekdayLetters[weekday - 1])
                        .font(.system(size: 10.5, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? Hum.ink : Hum.ink3)
                        .frame(width: 24, height: 22)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(on ? insetColor : Color.clear))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(on ? Hum.ink3 : ruleColor, lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Weekdays.names[weekday - 1])
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .help("The days this routine shows up. On other days it is off and the streak doesn't need it.")
    }

    private func submit() {
        voice.stop()
        let item = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !item.isEmpty, let today = store.day else { return }
        switch when {
        case .today:
            store.addOnce(item, on: today)
        case .onDate:
            let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
            let picked = Day(year: parts.year ?? today.year, month: parts.month ?? today.month, day: parts.day ?? today.day)
            store.addOnce(item, on: max(picked, today))
        case .everyDay:
            store.addRoutine(item)
        case .someDays:
            store.addRoutine(item, weekdays: days.isEmpty ? nil : days)
        }
        text = ""
        onDone()
    }
}
