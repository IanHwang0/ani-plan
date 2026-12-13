import AppKit
import StreakCore
import SwiftUI

/// The Appearance window: art style and background, each choice shown as the planner itself would
/// look with it. Opened from the gear menu. Picking applies at once; the planner and the pet change
/// behind the window.
@MainActor
final class AppearanceWindow {
    private var window: NSWindow?
    private let store: WidgetStore
    private let weather: WeatherController

    init(store: WidgetStore, weather: WeatherController) {
        self.store = store
        self.weather = weather
    }

    func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 860, height: 600),
                             styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.title = "Appearance"
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.backgroundColor = NSColor(Hum.paper)
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: AppearanceView(store: store, weather: weather))
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct AppearanceView: View {
    @ObservedObject var store: WidgetStore
    @ObservedObject var weather: WeatherController
    @AppStorage(AppTheme.key) private var themeRaw = AppTheme.paper.rawValue
    @AppStorage(PetArtStyle.key) private var styleRaw = PetArtStyle.default.rawValue
    @AppStorage(PetPhoto.enabledKey) private var photoOn = false
    @State private var advancedOpen = false

    private var background: PlannerBackground { PlannerBackground(stored: themeRaw) }
    private var style: PetArtStyle { PetArtStyle(stored: styleRaw) }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Appearance")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Hum.ink)
                Text("Pick how the planner and your pet look. Changes apply right away.")
                    .font(.system(size: 13))
                    .foregroundStyle(Hum.ink2)
            }
            HStack(alignment: .top, spacing: 28) {
                bigPreview
                VStack(alignment: .leading, spacing: 22) {
                    styleSection
                    backgroundSection
                }
                .frame(width: 478, alignment: .leading)
            }
            Rectangle().fill(Hum.rule).frame(height: 1)
            WeatherSection(weather: weather)
                .frame(width: 806, alignment: .leading)
            Rectangle().fill(Hum.rule).frame(height: 1)
            OpenAtLoginSection(login: LoginItem.shared)
            advanced
        }
        .padding(.horizontal, 28)
        .padding(.top, 6)
        .padding(.bottom, 26)
        .fontDesign(.rounded)
        .fixedSize()
    }

    /// The planner at its real size, on a stand-in for the desktop, with the pet on its sill.
    private var bigPreview: some View {
        ZStack(alignment: .top) {
            Desk()
            PlannerPreview(background: background, style: style, data: PreviewData(store: store, maxItems: 4),
                           full: true, animated: true)
                .id(background)
                .transition(.opacity)
                .padding(.top, 26)
        }
        .frame(width: 300, height: 492)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Hum.rule, lineWidth: 1))
        .animation(.easeInOut(duration: 0.25), value: background)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview of the planner with the \(background.label) background")
    }

    private var styleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Art style")
            HStack(spacing: 12) {
                ForEach(PetArtStyle.allCases, id: \.self) { s in
                    StyleCard(style: s, selected: s == style) {
                        withAnimation(Hum.spring) { styleRaw = s.rawValue }
                    }
                }
            }
            if photoOn {
                Text("Your photo pet keeps its own look. Art style changes the cat, dog, red panda and rabbit.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Hum.ink3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var backgroundSection: some View {
        let data = PreviewData(store: store, maxItems: 3)
        let columns = Array(repeating: GridItem(.fixed(BackgroundTile.width), spacing: 10), count: 4)
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Background")
            LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                ForEach(PlannerBackground.allCases, id: \.self) { b in
                    BackgroundTile(background: b, style: style, data: data, selected: b == background) {
                        withAnimation(Hum.spring) { themeRaw = b.rawValue }
                    }
                }
            }
        }
    }

    /// Hidden by default: keep the list in a Markdown file of your own (for editing it elsewhere).
    private var advanced: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation(Hum.spring) { advancedOpen.toggle() } } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .rotationEffect(.degrees(advancedOpen ? 90 : 0))
                    Text("Advanced")
                        .font(.system(size: 12.5, weight: .medium))
                }
                .foregroundStyle(Hum.ink2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if advancedOpen {
                VStack(alignment: .leading, spacing: 8) {
                    Text(store.usesBuiltInList
                         ? "Your list is kept with the app. To edit it in a text editor too, sync it with a Markdown file."
                         : "Your list is synced with \((store.goalsPath as NSString).abbreviatingWithTildeInPath). Edits in either place show up in both.")
                        .font(.system(size: 12))
                        .foregroundStyle(Hum.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    HStack(spacing: 8) {
                        smallButton("Sync with a Markdown file…") { store.chooseGoalsFile() }
                        smallButton("Show in Finder") { store.revealGoals() }
                        if !store.usesBuiltInList {
                            smallButton("Use the built-in list") { store.useBuiltInList() }
                                .help("Stop syncing. ani-plan goes back to the list it keeps with the app; your Markdown file is left as it is.")
                        }
                    }
                }
                .padding(.leading, 14)
            }
        }
    }

    private func smallButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(Hum.ink)
                .padding(.horizontal, 11)
                .frame(height: 26)
                .stock(13)
        }
        .buttonStyle(PressDown())
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Hum.ink)
    }
}

/// "Open at login", on by default: the planner is there when the Mac starts.
struct OpenAtLoginSection: View {
    @ObservedObject var login: LoginItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: Binding(get: { login.isOn }, set: { login.set($0) })) {
                Text("Open ani-plan when you log in")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Hum.ink)
            }
            .toggleStyle(.checkbox)
            Text(login.note ?? "Your planner and your pet are there as soon as your Mac starts. You can also change this in System Settings > General > Login Items.")
                .font(.system(size: 11.5))
                .foregroundStyle(Hum.ink3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 560, alignment: .leading)
        }
        .onAppear { login.refresh() }
    }
}

/// What a preview shows: the user's own list and streak when there is one, a sample otherwise.
struct PreviewData {
    struct Item { var text: String; var done: Bool }
    var items: [Item]
    var current: Int
    var best: Int
    var restDays: Int
    var recent: [DayMark]
    var day: Day?
    /// "22h 19m left today", when the day has a deadline.
    var timeLeft: String?
    var weekly: [Item]

    @MainActor
    init(store: WidgetStore, maxItems: Int) {
        let own = store.items.prefix(maxItems).map { Item(text: $0.text, done: $0.done) }
        items = own.isEmpty ? Array(Self.sample.prefix(maxItems)) : own
        current = store.current
        best = store.best
        restDays = store.restDays
        day = store.day
        timeLeft = store.risk.remaining.map { "\(Deadline.format($0)) left today" }
        weekly = store.weekly.prefix(2).map { Item(text: $0.text, done: $0.done) }
        recent = store.recent
        if recent.isEmpty, let today = store.day {
            let past = Dictionary(uniqueKeysWithValues: (1...6).map { (today.adding(days: -$0), true) })
            recent = Streak.recent(history: past, today: today)
        }
    }

    static let sample = [
        Item(text: "Drink a glass of water", done: true),
        Item(text: "Move for 10 minutes", done: true),
        Item(text: "One small step on something that matters", done: false),
        Item(text: "Read 10 pages", done: false),
    ]

    var doneCount: Int { items.filter(\.done).count }
}

/// The planner drawn from the same parts and sizes as the real one, on any background, with the
/// pet standing on its sill. `height` fixes the sheet's height (for the thumbnails); nil fits the content.
struct PlannerPreview: View {
    let background: PlannerBackground
    let style: PetArtStyle
    let data: PreviewData
    var height: CGFloat? = nil
    /// Also draw the deadline line and the week list, as the planner shows them.
    var full = false
    var animated = false
    @Environment(\.colorScheme) private var scheme

    private var ruleColor: Color { background.colors.map { Hum.dynamic($0.rule) } ?? Color.primary.opacity(0.12) }
    private var insetColor: Color { background.colors.map { Hum.dynamic($0.deep) } ?? Color.primary.opacity(0.05) }
    private var radius: CGFloat { background.isGlass ? 18 : PlannerMetrics.cornerRadius }

    var body: some View {
        VStack(alignment: .leading, spacing: PlannerMetrics.spacing) {
            header
            weekStrip
            if full, let timeLeft = data.timeLeft {
                HStack(spacing: 5) {
                    Image(systemName: "hourglass")
                    Text(timeLeft)
                }
                .font(.system(size: 10.5).monospacedDigit())
                .foregroundStyle(Hum.ink3)
            }
            VStack(alignment: .leading, spacing: 2) {
                ForEach(data.items.indices, id: \.self) { i in
                    ItemLine(text: data.items[i].text, done: data.items[i].done, oneLine: height != nil)
                }
            }
            if full, !data.weekly.isEmpty {
                Rectangle().fill(ruleColor).frame(height: 1)
                HStack(spacing: 5) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .rotationEffect(.degrees(90))
                    Text("This week").font(.system(size: 11.5, weight: .medium))
                }
                .foregroundStyle(Hum.ink2)
                ForEach(data.weekly.indices, id: \.self) { i in
                    ItemLine(text: data.weekly[i].text, done: data.weekly[i].done, small: true)
                }
            }
            Spacer(minLength: 0)
            footer
            sill
        }
        .padding(.horizontal, PlannerMetrics.padding)
        .padding(.top, PlannerMetrics.topPadding)
        .fontDesign(.rounded)
        .frame(width: PlannerMetrics.width, height: height, alignment: .top)
        .fixedSize(horizontal: false, vertical: height == nil)
        .background(sheet)
        .overlay(alignment: .bottomLeading) {
            PreviewPet(style: style, animated: animated)
                // Between the done count and the footer buttons, so it doesn't hide them.
                .offset(x: (PlannerMetrics.width - PetController.spriteSide) * 0.35)
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var sheet: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if let colors = background.colors {
            shape.fill(Hum.dynamic(colors.sheet))
                .overlay {
                    if background.hasGrain, let grain = PaperGrain.image(dark: scheme == .dark) {
                        Image(decorative: grain, scale: 1).resizable().clipShape(shape)
                    }
                }
                .overlay(shape.strokeBorder(Hum.dynamic(colors.rule), lineWidth: 1))
                .shadow(color: .black.opacity(0.22), radius: 10, y: 5)
        } else if #available(macOS 26.0, *) {
            Color.clear
                .glassEffect(.clear.tint(.white.opacity(0.10)), in: shape)
                .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
        } else {
            shape.fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Today")
                    .font(.system(size: PlannerMetrics.titleSize, weight: .semibold))
                    .foregroundStyle(Hum.ink)
                if let day = data.day {
                    Text(WidgetView.headerFormat.string(from: WidgetView.date(day)))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Hum.ink3)
                }
            }
            Spacer()
            Image(systemName: "pin")
                .font(.system(size: 12))
                .rotationEffect(.degrees(45))
                .foregroundStyle(Hum.ink3)
                .frame(width: 22, height: 22)
            StreakBadge(current: data.current, best: data.best, restDays: data.restDays)
        }
    }

    private var weekStrip: some View {
        HStack(spacing: 0) {
            ForEach(data.recent, id: \.day) { mark in
                let today = if case .today = mark.state { true } else { false }
                VStack(spacing: 3) {
                    DayStamp(state: mark.state)
                    Text(WidgetView.initial(mark.day))
                        .font(.system(size: 9, weight: today ? .semibold : .regular))
                        .foregroundStyle(today ? Hum.ink : Hum.ink3)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(insetColor))
    }

    private var footer: some View {
        HStack(spacing: 9) {
            Text("\(data.doneCount) of \(data.items.count) done")
                .font(.system(size: 10.5).monospacedDigit())
                .foregroundStyle(Hum.ink3)
            Spacer()
            ForEach(["plus", "list.bullet.rectangle", "calendar", "gearshape", "xmark"], id: \.self) { name in
                Image(systemName: name)
            }
        }
        .font(.system(size: 11.5))
        .foregroundStyle(Hum.ink2)
    }

    private var sill: some View {
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
        return shape
            .fill(insetColor)
            .overlay {
                if background.hasScene { SillScene(background: background).clipShape(shape) }
            }
            .overlay(alignment: .top) { Rectangle().fill(ruleColor).frame(height: 1) }
            .frame(height: PetController.sillHeight)
            .padding(.horizontal, -PlannerMetrics.padding)
            .padding(.top, -4)
    }
}

/// The current pet in a given art style, idle. A photo pet shows as itself unless `stockOnly`.
struct PreviewPet: View {
    var style: PetArtStyle
    var size: CGFloat = PetController.spriteSide
    var animated = false
    var stockOnly = false
    @AppStorage(PetController.kindKey) private var kindRaw = PetKind.cat.rawValue
    @AppStorage(PetPhoto.enabledKey) private var photoOn = false
    @AppStorage(PetPhoto.versionKey) private var photoVersion = 0

    var body: some View {
        Group {
            if animated {
                TimelineView(.animation(minimumInterval: 1 / FrameClock.fps)) { context in
                    picture(tick: Int(context.date.timeIntervalSinceReferenceDate * FrameClock.fps))
                }
            } else {
                picture(tick: 0)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func picture(tick: Int) -> some View {
        if !stockOnly, photoOn, PetPhoto.look(version: photoVersion) == nil,
           let photo = PetPhoto.image(version: photoVersion) {
            Image(decorative: photo, scale: 1).resizable().aspectRatio(contentMode: .fit)
                .frame(width: size, height: size, alignment: .bottom)
        } else {
            let frames = frames()
            if frames.isEmpty {
                Image(systemName: "pawprint.fill").font(.system(size: size * 0.4)).foregroundStyle(Hum.ink3)
            } else {
                let frame = frames[tick % frames.count]
                Image(decorative: frame, scale: 1)
                    .resizable()
                    .interpolation(frame.width > 48 ? .high : .none)
            }
        }
    }

    private func frames() -> [CGImage] {
        if !stockOnly, photoOn, let look = PetPhoto.look(version: photoVersion) {
            return SpriteSheets.frames(look: look, action: .idle)
        }
        return SpriteSheets.frames(kind: PetKind(rawValue: kindRaw) ?? .cat, style: style, action: .idle)
    }
}

/// A stand-in for the desktop behind the planner: a soft wash with two blurred shapes, so glass has
/// something to show through and the sheets read as floating.
struct Desk: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            ZStack {
                LinearGradient(colors: dark ? [Color(hex: 0x1E2C38), Color(hex: 0x2E2730)]
                                            : [Color(hex: 0xA9C3D0), Color(hex: 0xEAD9C2)],
                               startPoint: .top, endPoint: .bottom)
                Circle().fill(Color(hex: dark ? 0x7A4B3E : 0xF2A27E).opacity(0.75))
                    .frame(width: w * 0.7, height: w * 0.7)
                    .position(x: w * 0.85, y: h * 0.3)
                    .blur(radius: w * 0.12)
                Circle().fill(Color(hex: dark ? 0x2F5F5C : 0x6FA8A2).opacity(0.7))
                    .frame(width: w * 0.8, height: w * 0.8)
                    .position(x: w * 0.12, y: h * 0.78)
                    .blur(radius: w * 0.14)
            }
        }
        .accessibilityHidden(true)
    }
}

private extension Color {
    init(hex: UInt32) { self.init(nsColor: NSColor(hex: hex)) }
}

/// One art style: the pet idling in it, the name and a line about it.
struct StyleCard: View {
    var style: PetArtStyle
    var selected: Bool
    var action: () -> Void

    private var subtitle: String {
        switch style {
        case .pixel: "Crisp 48-pixel sprite"
        case .soft: "Hand-drawn and smooth"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                PreviewPet(style: style, size: 64, animated: true, stockOnly: true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(style.label).font(.system(size: 14, weight: .medium)).foregroundStyle(Hum.ink)
                    Text(subtitle).font(.system(size: 11.5)).foregroundStyle(Hum.ink2)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Hum.card))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(selected ? Hum.ink : Hum.ink3.opacity(0.35), lineWidth: selected ? 2 : 1))
            .overlay(alignment: .topTrailing) {
                if selected { CheckMark(done: true, size: 18).padding(7).transition(.scale.combined(with: .opacity)) }
            }
            .shadow(color: Hum.ink.opacity(0.07), radius: 2, x: 1, y: 1.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDown())
        .accessibilityLabel("\(style.label) art style")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// One background: the planner on it, shrunk onto a piece of desk, with its name underneath.
struct BackgroundTile: View {
    static let width: CGFloat = 112
    private static let tileHeight: CGFloat = 126
    private static let sheetHeight: CGFloat = 272
    private static let scale: CGFloat = 0.38

    var background: PlannerBackground
    var style: PetArtStyle
    var data: PreviewData
    var selected: Bool
    var action: () -> Void

    private var subtitle: String {
        if let kind = background.madeFor { return "Made for \(kind.plural)" }
        return switch background {
        case .paper: "With a faint grain"
        case .plain: "No texture"
        case .mint: "Pale sage"
        case .glass: "See-through"
        default: ""
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                ZStack {
                    Desk()
                    PlannerPreview(background: background, style: style, data: data, height: Self.sheetHeight)
                        .scaleEffect(Self.scale)
                        .frame(width: PlannerMetrics.width * Self.scale, height: Self.sheetHeight * Self.scale)
                }
                .frame(width: Self.width, height: Self.tileHeight)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(selected ? Hum.ink : Hum.rule, lineWidth: selected ? 2 : 1))
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(background.label).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Hum.ink)
                        if selected { CheckMark(done: true, size: 13).transition(.scale.combined(with: .opacity)) }
                    }
                    Text(subtitle).font(.system(size: 10.5)).foregroundStyle(Hum.ink3).lineLimit(1)
                }
                .padding(.leading, 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDown())
        .accessibilityLabel("\(background.label) background")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

extension PetKind {
    /// "cats", "red pandas": for "Made for …".
    var plural: String {
        switch self {
        case .cat: "cats"
        case .dog: "dogs"
        case .redPanda: "red pandas"
        case .rabbit: "rabbits"
        }
    }
}
