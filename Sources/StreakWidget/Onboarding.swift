import AppKit
import StreakCore
import SwiftUI

/// The first-run walkthrough: five short pages, one question each, with the pet on every page.
/// Paper and card stock (the Hum look), a pet that talks in short warm lines (after Finch), and a
/// hands-on first check-off (after Duolingo's "try it before you sign up"). Skippable at any point.
@MainActor
final class OnboardingController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let model: OnboardingModel
    private var onClose: () -> Void

    private let weather: WeatherController

    init(store: WidgetStore, weather: WeatherController, onClose: @escaping () -> Void) {
        model = OnboardingModel(store: store)
        self.weather = weather
        self.onClose = onClose
        super.init()
    }

    /// `alone` shows one page by itself, with no dots or Back: the weather question for people
    /// who took the tour before it had one.
    func show(step: Int = 0, alone: Bool = false) {
        model.step = max(0, min(OnboardingModel.lastStep, step))
        model.alone = alone
        let view = OnboardingView(model: model, weather: weather) { [weak self] in self?.window?.close() }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 580),
                              styleMask: [.titled, .closable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(Hum.paper)
        window.contentView = NSHostingView(rootView: view)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        // Closing the weather question on its own counts as "not now": it is asked once.
        if model.alone { UserDefaults.standard.set(true, forKey: WeatherController.askedKey) }
        model.finish()
        window = nil
        onClose()
    }
}

/// Card stock lit from the top left: a short, soft shadow down and to the right.
extension View {
    func stock(_ radius: CGFloat, fill: Color = Hum.card, lifted: Bool = false) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
                .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Hum.rule, lineWidth: 1))
                .shadow(color: Hum.ink.opacity(lifted ? 0.14 : 0.07), radius: lifted ? 6 : 2, x: 1, y: lifted ? 3 : 1.5)
        )
    }
}

/// Which pet the user picked on the second page.
enum BuddyChoice: Equatable {
    case kind(PetKind)
    case saved(UUID)
}

@MainActor
final class OnboardingModel: ObservableObject {
    static let lastStep = 4
    static let weatherStep = 3
    @Published var step = 0
    /// One page by itself (see `OnboardingController.show(step:alone:)`).
    var alone = false
    @Published var choice: BuddyChoice
    /// How a stock animal is drawn; picked right under the animal cards.
    @Published var style = PetArtStyle(stored: UserDefaults.standard.string(forKey: PetArtStyle.key))
    @Published var tasks: [String]
    /// Page four's practice list: which practice items are ticked.
    @Published var tried: Set<Int> = []
    /// Set when a practice item is ticked, to play the cheer.
    @Published var cheerAt: Date?
    @Published var libraryVersion = PetPhoto.currentVersion
    let store: WidgetStore
    /// True when the list file still holds only the starter items, so page three may rewrite them.
    let listIsFresh: Bool

    init(store: WidgetStore) {
        self.store = store
        let starter = GoalsDocument.starterItems
        let current = store.routines.map(\.item.text)
        listIsFresh = current.isEmpty || current == starter
        tasks = listIsFresh ? starter : current
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: PetPhoto.enabledKey), let id = PetPhoto.library().activeID {
            choice = .saved(id)
        } else {
            choice = .kind(PetKind(rawValue: defaults.string(forKey: PetController.kindKey) ?? "") ?? .cat)
        }
    }

    var pets: [SavedPet] { PetPhoto.library(version: libraryVersion).pets }

    /// Frames for the chosen pet doing `action`.
    func frames(_ action: PetAction, coat: Bool = false) -> [CGImage] {
        switch choice {
        case .kind(let kind):
            return SpriteSheets.frames(kind: kind, style: style, action: action, coat: coat)
        case .saved(let id):
            guard let look = pets.first(where: { $0.id == id })?.look else {
                return SpriteSheets.frames(kind: .cat, action: action)
            }
            return SpriteSheets.frames(look: look, action: action, coat: coat)
        }
    }

    /// True for the stock cat or dog (needs "the"), false for a named photo pet.
    var choiceIsKind: Bool { if case .kind = choice { true } else { false } }

    var buddyName: String {
        switch choice {
        case .kind(let kind): kind.label.lowercased()
        case .saved(let id): pets.first { $0.id == id }?.name ?? "buddy"
        }
    }

    func addPhotoPet() {
        let before = Set(pets.map(\.id))
        PetPhoto.choose()
        libraryVersion = PetPhoto.currentVersion
        if let new = pets.first(where: { !before.contains($0.id) }) { choice = .saved(new.id) }
    }

    func applyChoice() {
        let defaults = UserDefaults.standard
        switch choice {
        case .kind(let kind):
            defaults.set(kind.rawValue, forKey: PetController.kindKey)
            defaults.set(style.rawValue, forKey: PetArtStyle.key)
            defaults.set(false, forKey: PetPhoto.enabledKey)
        case .saved(let id):
            if let pet = pets.first(where: { $0.id == id }) {
                defaults.set(pet.look.kind.rawValue, forKey: PetController.kindKey)
            }
            PetPhoto.pick(id)
        }
    }

    func applyTasks() {
        let cleaned = tasks.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard listIsFresh, !cleaned.isEmpty, cleaned != store.routines.map(\.item.text) else { return }
        store.replaceDaily(with: cleaned)
    }

    /// Saves whatever was chosen so far. Called when the window closes, also on Skip.
    func finish() {
        // The lone weather question changes nothing else.
        guard !alone else { return }
        applyChoice()
        applyTasks()
    }

    func tick(_ index: Int) {
        if tried.contains(index) {
            tried.remove(index)
        } else {
            tried.insert(index)
            cheerAt = Date()
        }
    }
}

struct OnboardingView: View {
    @ObservedObject var model: OnboardingModel
    @ObservedObject var weather: WeatherController
    var close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch model.step {
                case 0: welcome
                case 1: buddy
                case 2: list
                case OnboardingModel.weatherStep: weatherPage
                default: tryIt
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            .id(model.step)
            footer
        }
        .padding(.horizontal, 32)
        .padding(.top, 36)
        .padding(.bottom, 26)
        .frame(width: 480, height: 580)
        .background(LinearGradient(colors: [Hum.paper, Hum.paperDeep], startPoint: .top, endPoint: .bottom))
        .foregroundStyle(Hum.ink)
        .fontDesign(.rounded)
    }

    // MARK: Chrome

    private var header: some View {
        HStack {
            HStack(spacing: 6) {
                ForEach(model.alone ? [] : Array(0...OnboardingModel.lastStep), id: \.self) { i in
                    Capsule()
                        .fill(i <= model.step ? Hum.ink : Hum.ink.opacity(0.15))
                        .frame(width: i == model.step ? 22 : 8, height: 8)
                }
            }
            .animation(Hum.spring, value: model.step)
            Spacer()
            if model.step < OnboardingModel.lastStep, !model.alone {
                Button("Skip", action: close)
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Hum.ink2)
            }
        }
        .frame(height: 20)
    }

    private var footer: some View {
        HStack {
            if model.step > 0, !model.alone {
                Button { go(model.step - 1) } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .stock(22)
                }
                .buttonStyle(PressDown())
                .foregroundStyle(Hum.ink2)
                .help("Back")
            }
            Spacer(minLength: 12)
            Button { next() } label: {
                Text(primaryTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color(nsColor: NSColor(hex: 0x12161C)))
                    .frame(maxWidth: model.step == 0 ? .infinity : 220)
                    .frame(height: 48)
                    .background(Capsule().fill(Hum.pear))
                    // Card stock: a darker lip under the button that it presses down onto.
                    .background(Capsule().fill(Hum.pearLip).offset(y: 4))
            }
            .buttonStyle(PressDown())
            .keyboardShortcut(.defaultAction)
        }
    }

    private var primaryTitle: String {
        switch model.step {
        case 0: "Let's begin"
        case 1: model.choiceIsKind ? "Choose the \(model.buddyName)" : "Choose \(model.buddyName)"
        case 2: model.listIsFresh ? "Save my list" : "Looks good"
        case OnboardingModel.weatherStep: weather.place == nil ? "Not now" : "Continue"
        default: "Start my day"
        }
    }

    private func next() {
        switch model.step {
        case 1: model.applyChoice()
        case 2: model.applyTasks()
        case OnboardingModel.weatherStep:
            UserDefaults.standard.set(true, forKey: WeatherController.askedKey)
            if model.alone { close(); return }
        case OnboardingModel.lastStep: close(); return
        default: break
        }
        go(model.step + 1)
    }

    private func go(_ step: Int) {
        withAnimation(Hum.spring) { model.step = step }
    }

    // MARK: Pages

    private var welcome: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            Bubble(text: "I'll keep you company while you work.")
            AnimatedPet(model: model, action: .idle, size: 150)
                .background(Circle().fill(Hum.card).frame(width: 190, height: 190)
                    .overlay(Circle().strokeBorder(Hum.rule, lineWidth: 1).frame(width: 190, height: 190))
                    .shadow(color: Hum.ink.opacity(0.08), radius: 4, x: 1, y: 3))
                .padding(.vertical, 12)
            Text("Meet your desk buddy")
                .font(.system(size: 28, weight: .semibold))
            Text("A tiny daily checklist with a pet at the edge of your screen. Finish today's list and your buddy curls up for a nap.")
                .font(.system(size: 15))
                .foregroundStyle(Hum.ink2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var buddy: some View {
        VStack(spacing: 14) {
            Text("Who's your buddy?")
                .font(.system(size: 26, weight: .semibold))
                .padding(.top, 18)
            AnimatedPet(model: model, action: .walk, size: 104)
                .frame(height: 108)
            if model.choiceIsKind {
                PillToggle(options: PetArtStyle.allCases, label: \.label, selection: $model.style)
                    .accessibilityLabel("Art style")
            }
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 10) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                        ForEach(PetKind.allCases, id: \.self) { kind in
                            BuddyCard(title: kind.label,
                                      picture: SpriteSheets.frames(kind: kind, style: model.style, action: .idle).first,
                                      symbol: kind.symbol, selected: model.choice == .kind(kind)) {
                                model.choice = .kind(kind)
                            }
                        }
                        ForEach(model.pets) { pet in
                            BuddyCard(title: pet.name, picture: PetPhoto.picture(for: pet.id),
                                      symbol: pet.look.kind.symbol, selected: model.choice == .saved(pet.id)) {
                                model.choice = .saved(pet.id)
                            }
                        }
                    }
                    PhotoPetRow(hasPets: !model.pets.isEmpty) { model.addPhotoPet() }
                }
                .padding(4)
            }
            Text("Your photo is read on this Mac and never kept. You can switch anytime from the gear menu.")
                .font(.system(size: 12))
                .foregroundStyle(Hum.ink2)
                .multilineTextAlignment(.center)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(spacing: 8) {
                Text(model.listIsFresh ? "What will you do every day?" : "Your daily list")
                    .font(.system(size: 26, weight: .semibold))
                Text(model.listIsFresh
                     ? "Keep it small: two or three things you can finish on a busy day. They uncheck themselves each morning."
                     : "ani-plan found your list. It unchecks itself each morning.")
                    .font(.system(size: 14))
                    .foregroundStyle(Hum.ink2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 18)
            VStack(spacing: 8) {
                ForEach(model.tasks.indices, id: \.self) { i in
                    HStack(spacing: 12) {
                        CheckMark(done: false, size: 20)
                        if model.listIsFresh {
                            TextField("Something small", text: $model.tasks[i])
                                .textFieldStyle(.plain)
                                .font(.system(size: 16, weight: .medium))
                            if model.tasks.count > 1 {
                                Button { model.tasks.remove(at: i) } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(Hum.ink3)
                                }
                                .buttonStyle(.plain)
                            }
                        } else {
                            Text(model.tasks[i]).font(.system(size: 16, weight: .medium))
                            Spacer()
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .stock(16)
                }
                if model.listIsFresh, model.tasks.count < 5 {
                    Button { model.tasks.append("") } label: {
                        Label("Add one", systemImage: "plus")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Hum.ink2)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 4)
                }
            }
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "repeat").foregroundStyle(Hum.ink3)
                Text("These come back every day and keep the streak. For one-off things, press + in the panel and type them.")
                    .font(.system(size: 12))
                    .foregroundStyle(Hum.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 12)
        }
    }

    /// Real weather on the planner: a city typed in, or this Mac's location, or not now.
    private var weatherPage: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return VStack(spacing: 14) {
            Text("Bring the weather in?")
                .font(.system(size: 26, weight: .semibold))
                .padding(.top, 18)
            ZStack(alignment: .bottom) {
                shape.fill(Hum.paperDeep)
                WeatherEffectView(kind: weatherPreview, paused: false)
                    .clipShape(shape)
                    .id(weatherPreview)
                    .transition(.opacity)
                AnimatedPet(model: model, action: .idle, size: 84,
                            prop: PetDress.prop(holiday: nil, weather: weatherPreview, temperature: nil),
                            coat: PetDress.coat(weather: weatherPreview))
                    .padding(.bottom, 4)
            }
            .frame(height: 140)
            .overlay(shape.strokeBorder(Hum.rule, lineWidth: 1))
            .animation(.easeInOut(duration: 0.4), value: weatherPreview)
            Text("On rainy days rain falls behind your list, on snowy days snow. Your buddy dresses for it too.")
                .font(.system(size: 14))
                .foregroundStyle(Hum.ink2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            WeatherPlaceField(weather: weather, large: true)
            Spacer(minLength: 0)
            Text("For this, a rounded location (about 1 km) goes to MET Norway's free forecast every few hours. Change it anytime in Appearance.")
                .font(.system(size: 12))
                .foregroundStyle(Hum.ink2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 8)
        }
    }

    /// Live rain or snow once a place is set; snow until then.
    private var weatherPreview: WeatherKind {
        if let kind = weather.kind, kind != .clear { return kind }
        return .snow
    }

    private var tryIt: some View {
        let practice = Array(model.tasks.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.prefix(3))
        let items = practice.isEmpty ? ["Something small"] : practice
        return VStack(spacing: 14) {
            Text("Try it: tick one off")
                .font(.system(size: 26, weight: .semibold))
                .padding(.top, 18)
            ZStack(alignment: .bottom) {
                VStack(spacing: 8) {
                    ForEach(items.indices, id: \.self) { i in
                        let done = model.tried.contains(i)
                        Button { withAnimation(Hum.spring) { model.tick(i) } } label: {
                            HStack(spacing: 12) {
                                CheckMark(done: done, size: 22)
                                Text(items[i])
                                    .font(.system(size: 15, weight: .medium))
                                    .strikethrough(done, color: Hum.ink3)
                                    .foregroundStyle(done ? Hum.ink3 : Hum.ink)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 44)
                            .stock(12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Color.clear.frame(height: 78)
                }
                .padding(12)
                .stock(24, fill: Hum.paperDeep)
                CheerPet(model: model, total: items.count)
                    .padding(.bottom, 4)
            }
            VStack(alignment: .leading, spacing: 9) {
                Tip(icon: "arrow.right.to.line", text: "Push your pointer against the right screen edge to open the planner.")
                Tip(icon: "cursorarrow.click", text: "Or click your \(model.buddyName) peeking out from that edge.")
                Tip(icon: "moon.zzz.fill", text: "Once today's list is done, it curls up for a nap.")
            }
            .padding(.top, 2)
            Spacer(minLength: 0)
        }
    }
}

// MARK: Pieces

/// The chosen pet playing `action` on a loop: pixel art with hard edges, soft art smoothed.
struct AnimatedPet: View {
    @ObservedObject var model: OnboardingModel
    var action: PetAction
    var size: CGFloat
    var flipped = false
    /// A hat on the pet, or its raincoat (the weather page).
    var prop: PetProp?
    var coat = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / FrameClock.fps)) { context in
            let frames = model.frames(action, coat: coat)
            let n = Int(context.date.timeIntervalSinceReferenceDate * FrameClock.fps)
            if frames.isEmpty {
                Image(systemName: "pawprint.fill").font(.system(size: size * 0.4)).foregroundStyle(Hum.ink3)
            } else {
                let frame = frames[n % frames.count]
                Image(decorative: frame, scale: 1)
                    .resizable()
                    .interpolation(frame.width > 48 ? .high : .none)
                    .frame(width: size, height: size)
                    .overlay(alignment: .topLeading) { PropOverlay(prop: prop, frame: frame, side: size) }
                    .scaleEffect(x: flipped ? -1 : 1, y: 1)
            }
        }
        .frame(width: size, height: size)
    }
}

/// The pet under the practice list: it cheers for 1.2 s after each tick, then sits.
struct CheerPet: View {
    @ObservedObject var model: OnboardingModel
    var total: Int

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / FrameClock.fps)) { context in
            let cheering = model.cheerAt.map { context.date.timeIntervalSince($0) < 1.6 } ?? false
            let allDone = model.tried.count == total
            HStack(alignment: .bottom, spacing: 6) {
                AnimatedPet(model: model, action: cheering ? .cheer : (allDone ? .done : .idle), size: 72)
                if cheering || allDone {
                    Bubble(text: allDone ? "All done. See you tomorrow." : "\(model.tried.count) of \(total)", small: true)
                        .padding(.bottom, 40)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(Hum.spring, value: cheering || allDone)
        }
    }
}

struct Bubble: View {
    var text: String
    var small = false

    var body: some View {
        Text(text)
            .font(.system(size: small ? 13 : 15, weight: .medium))
            .padding(.horizontal, small ? 12 : 16)
            .padding(.vertical, small ? 8 : 10)
            .stock(16, lifted: true)
            .overlay(alignment: .bottom) {
                Image(systemName: "triangle.fill")
                    .font(.system(size: 10))
                    .rotationEffect(.degrees(180))
                    .foregroundStyle(Hum.card)
                    .offset(y: 7)
            }
            .fixedSize()
    }
}

struct BuddyCard: View {
    var title: String
    var picture: CGImage? = nil
    var symbol: String
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                if let picture {
                    Image(decorative: picture, scale: 1)
                        .resizable()
                        .interpolation(picture.width > 48 ? .high : .none)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 52, height: 52)
                } else {
                    Image(systemName: symbol).font(.system(size: 24, weight: .regular)).frame(height: 52)
                        .foregroundStyle(Hum.ink2)
                }
                Text(title).font(.system(size: 14, weight: .medium)).lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Hum.card))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? Hum.ink : Hum.ink3.opacity(0.35), lineWidth: selected ? 2 : 1)
            )
            // The chosen card gets the pear check, the same mark as a done item.
            .overlay(alignment: .topTrailing) {
                if selected { CheckMark(done: true, size: 20).padding(6).transition(.scale.combined(with: .opacity)) }
            }
            .shadow(color: Hum.ink.opacity(0.07), radius: 2, x: 1, y: 1.5)
            .animation(Hum.spring, value: selected)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDown())
    }
}

/// The way in for a photo pet: a slim dashed card under the animals.
struct PhotoPetRow: View {
    var hasPets: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "camera")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(Hum.ink2)
                Text(hasPets ? "Add another pet from a photo" : "My own pet, from a photo")
                    .font(.system(size: 14, weight: .medium))
                Spacer(minLength: 0)
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Hum.ink3)
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 44)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Hum.ink3.opacity(0.8), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDown())
    }
}

/// Two or three choices on a paper track; the chosen one is a raised card. Hum's stand-in for the
/// blue segmented control.
struct PillToggle<Option: Hashable>: View {
    var options: [Option]
    var label: KeyPath<Option, String>
    @Binding var selection: Option
    @Namespace private var knob

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { option in
                let on = option == selection
                Button { withAnimation(Hum.spring) { selection = option } } label: {
                    Text(option[keyPath: label])
                        .font(.system(size: 13, weight: on ? .semibold : .medium))
                        .foregroundStyle(on ? Hum.ink : Hum.ink2)
                        .frame(width: 84, height: 28)
                        .background {
                            if on {
                                Capsule().fill(Hum.card)
                                    .overlay(Capsule().strokeBorder(Hum.rule, lineWidth: 1))
                                    .shadow(color: Hum.ink.opacity(0.1), radius: 2, x: 0, y: 1)
                                    .matchedGeometryEffect(id: "knob", in: knob)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(Hum.paperDeep).overlay(Capsule().strokeBorder(Hum.rule, lineWidth: 1)))
    }
}

struct Tip: View {
    var icon: String
    var text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Hum.ink2)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Hum.paperDeep))
                .overlay(Circle().strokeBorder(Hum.rule, lineWidth: 1))
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Hum.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
    }
}

/// Buttons sink a little while pressed.
struct PressDown: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}
