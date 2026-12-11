import AppKit
import StreakCore
import SwiftUI

/// The first-run walkthrough: four short pages, one question each, with the pet on every page.
/// Warm pastel colours and a talking pet, after Finch and Duolingo; a hands-on first check-off,
/// after Duolingo's "try it before you sign up". Skippable at any point.
@MainActor
final class OnboardingController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let model: OnboardingModel
    private var onClose: () -> Void

    init(store: WidgetStore, onClose: @escaping () -> Void) {
        model = OnboardingModel(store: store)
        self.onClose = onClose
        super.init()
    }

    func show(step: Int = 0) {
        model.step = max(0, min(OnboardingModel.lastStep, step))
        let view = OnboardingView(model: model) { [weak self] in self?.window?.close() }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 580),
                              styleMask: [.titled, .closable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(Pastel.cream)
        window.contentView = NSHostingView(rootView: view)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        model.finish()
        window = nil
        onClose()
    }
}

enum Pastel {
    static let cream = Color(red: 1.0, green: 0.973, blue: 0.941)
    static let blush = Color(red: 1.0, green: 0.925, blue: 0.890)
    static let peach = Color(red: 1.0, green: 0.580, blue: 0.455)
    static let peachDeep = Color(red: 0.925, green: 0.455, blue: 0.345)
    static let mint = Color(red: 0.690, green: 0.890, blue: 0.800)
    static let mintDeep = Color(red: 0.247, green: 0.659, blue: 0.494)
    static let ink = Color(red: 0.290, green: 0.231, blue: 0.208)
    static let soft = Color(red: 0.549, green: 0.482, blue: 0.451)
    static let card = Color.white
}

/// Which pet the user picked on the second page.
enum BuddyChoice: Equatable {
    case kind(PetKind)
    case saved(UUID)
}

@MainActor
final class OnboardingModel: ObservableObject {
    static let lastStep = 3
    @Published var step = 0
    @Published var choice: BuddyChoice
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
        let current = store.items.map(\.text)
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
    func frames(_ action: PetAction) -> [CGImage] {
        switch choice {
        case .kind(let kind):
            return SpriteSheets.frames(kind: kind, action: action)
        case .saved(let id):
            guard let look = pets.first(where: { $0.id == id })?.look else {
                return SpriteSheets.frames(kind: .cat, action: action)
            }
            return SpriteSheets.frames(look: look, action: action)
        }
    }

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
        guard listIsFresh, !cleaned.isEmpty, cleaned != store.items.map(\.text) else { return }
        store.replaceDaily(with: cleaned)
    }

    /// Saves whatever was chosen so far. Called when the window closes, also on Skip.
    func finish() {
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
    var close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch model.step {
                case 0: welcome
                case 1: buddy
                case 2: list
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
        .background(LinearGradient(colors: [Pastel.cream, Pastel.blush], startPoint: .top, endPoint: .bottom))
        .foregroundStyle(Pastel.ink)
        .fontDesign(.rounded)
    }

    // MARK: Chrome

    private var header: some View {
        HStack {
            HStack(spacing: 6) {
                ForEach(0...OnboardingModel.lastStep, id: \.self) { i in
                    Capsule()
                        .fill(i <= model.step ? Pastel.peach : Pastel.peach.opacity(0.22))
                        .frame(width: i == model.step ? 22 : 8, height: 8)
                }
            }
            .animation(.spring(duration: 0.35), value: model.step)
            Spacer()
            if model.step < OnboardingModel.lastStep {
                Button("Skip", action: close)
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Pastel.soft)
            }
        }
    }

    private var footer: some View {
        HStack {
            if model.step > 0 {
                Button { go(model.step - 1) } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Pastel.card))
                        .shadow(color: Pastel.peach.opacity(0.18), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Pastel.soft)
            }
            Spacer(minLength: 12)
            Button { next() } label: {
                Text(primaryTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: model.step == 0 ? .infinity : 220)
                    .frame(height: 48)
                    .background(Capsule().fill(Pastel.peach))
                    // A darker lip under the button, Duolingo style.
                    .background(Capsule().fill(Pastel.peachDeep).offset(y: 4))
            }
            .buttonStyle(PressDown())
            .keyboardShortcut(.defaultAction)
        }
    }

    private var primaryTitle: String {
        switch model.step {
        case 0: "Let's begin"
        case 1: "This one!"
        case 2: model.listIsFresh ? "Save my list" : "Looks good"
        default: "Start my day"
        }
    }

    private func next() {
        switch model.step {
        case 1: model.applyChoice()
        case 2: model.applyTasks()
        case OnboardingModel.lastStep: close(); return
        default: break
        }
        go(model.step + 1)
    }

    private func go(_ step: Int) {
        withAnimation(.spring(duration: 0.4)) { model.step = step }
    }

    // MARK: Pages

    private var welcome: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            Bubble(text: "Hi! I'll keep you company while you work.")
            AnimatedPet(model: model, action: .idle, size: 150)
                .background(Circle().fill(Pastel.card).frame(width: 190, height: 190)
                    .shadow(color: Pastel.peach.opacity(0.2), radius: 18, y: 6))
                .padding(.vertical, 12)
            Text("Meet your desk buddy")
                .font(.system(size: 28, weight: .heavy))
            Text("ani-plan is a tiny daily checklist with a pet living at the edge of your screen. Finish today's list and your buddy curls up for a happy nap, and your streak grows.")
                .font(.system(size: 15))
                .foregroundStyle(Pastel.soft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var buddy: some View {
        VStack(spacing: 14) {
            Text("Who's your buddy?")
                .font(.system(size: 26, weight: .heavy))
                .padding(.top, 18)
            AnimatedPet(model: model, action: .walk, size: 104)
                .frame(height: 108)
            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 10)], spacing: 10) {
                    BuddyCard(title: "Cat", emoji: "🐱", selected: model.choice == .kind(.cat)) {
                        model.choice = .kind(.cat)
                    }
                    BuddyCard(title: "Dog", emoji: "🐶", selected: model.choice == .kind(.dog)) {
                        model.choice = .kind(.dog)
                    }
                    ForEach(model.pets) { pet in
                        BuddyCard(title: pet.name, picture: PetPhoto.picture(for: pet.id),
                                  emoji: pet.look.kind.emoji, selected: model.choice == .saved(pet.id)) {
                            model.choice = .saved(pet.id)
                        }
                    }
                    BuddyCard(title: "My own pet", emoji: "📷", subtitle: "from a photo", selected: false, dashed: true) {
                        model.addPhotoPet()
                    }
                }
                .padding(4)
            }
            Text("Your photo is read on this Mac and never kept. You can switch anytime from the gear menu.")
                .font(.system(size: 12))
                .foregroundStyle(Pastel.soft)
                .multilineTextAlignment(.center)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(model.listIsFresh ? "What will you do every day?" : "Your daily list")
                .font(.system(size: 26, weight: .heavy))
                .padding(.top, 18)
            Text(model.listIsFresh
                 ? "Keep it small: two or three things you can finish on a busy day. They uncheck themselves each morning."
                 : "ani-plan found your list. It unchecks itself each morning.")
                .font(.system(size: 14))
                .foregroundStyle(Pastel.soft)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 10) {
                ForEach(model.tasks.indices, id: \.self) { i in
                    HStack(spacing: 12) {
                        Circle().strokeBorder(Pastel.peach, lineWidth: 2.5).frame(width: 22, height: 22)
                        if model.listIsFresh {
                            TextField("Something small", text: $model.tasks[i])
                                .textFieldStyle(.plain)
                                .font(.system(size: 16, weight: .medium))
                            if model.tasks.count > 1 {
                                Button { model.tasks.remove(at: i) } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(Pastel.soft.opacity(0.5))
                                }
                                .buttonStyle(.plain)
                            }
                        } else {
                            Text(model.tasks[i]).font(.system(size: 16, weight: .medium))
                            Spacer()
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 50)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Pastel.card)
                        .shadow(color: Pastel.peach.opacity(0.12), radius: 6, y: 2))
                }
                if model.listIsFresh, model.tasks.count < 5 {
                    Button { model.tasks.append("") } label: {
                        Label("Add one", systemImage: "plus")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Pastel.peachDeep)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 4)
                }
            }
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "doc.text").foregroundStyle(Pastel.soft)
                Text("Saved in \((model.store.goalsPath as NSString).abbreviatingWithTildeInPath), a plain text file you can also edit in any editor.")
                    .font(.system(size: 12))
                    .foregroundStyle(Pastel.soft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var tryIt: some View {
        let practice = Array(model.tasks.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.prefix(3))
        let items = practice.isEmpty ? ["Something small"] : practice
        return VStack(spacing: 14) {
            Text("Try it: tick one off")
                .font(.system(size: 26, weight: .heavy))
                .padding(.top, 18)
            ZStack(alignment: .bottom) {
                VStack(spacing: 8) {
                    ForEach(items.indices, id: \.self) { i in
                        let done = model.tried.contains(i)
                        Button { withAnimation(.spring(duration: 0.3)) { model.tick(i) } } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().strokeBorder(done ? Pastel.mintDeep : Pastel.peach, lineWidth: 2.5)
                                    if done {
                                        Circle().fill(Pastel.mintDeep)
                                        Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .frame(width: 22, height: 22)
                                Text(items[i])
                                    .font(.system(size: 15, weight: .medium))
                                    .strikethrough(done, color: Pastel.soft)
                                    .foregroundStyle(done ? Pastel.soft : Pastel.ink)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 42)
                            .background(RoundedRectangle(cornerRadius: 14).fill(done ? Pastel.mint.opacity(0.35) : Pastel.card))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Color.clear.frame(height: 78)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 22).fill(Pastel.card.opacity(0.6))
                    .shadow(color: Pastel.peach.opacity(0.15), radius: 10, y: 4))
                CheerPet(model: model, total: items.count)
                    .padding(.bottom, 4)
            }
            VStack(alignment: .leading, spacing: 9) {
                Tip(icon: "arrow.right.to.line", text: "Push your pointer against the right screen edge to open the planner.")
                Tip(icon: "pawprint.fill", text: "Or click your \(model.buddyName) peeking out from that edge.")
                Tip(icon: "moon.zzz.fill", text: "Once today's list is done, it curls up for a nap.")
            }
            .padding(.top, 2)
            Spacer(minLength: 0)
        }
    }
}

// MARK: Pieces

/// The chosen pet playing `action` on a loop, drawn with hard pixel edges.
struct AnimatedPet: View {
    @ObservedObject var model: OnboardingModel
    var action: PetAction
    var size: CGFloat
    var flipped = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / FrameClock.fps)) { context in
            let frames = model.frames(action)
            let n = Int(context.date.timeIntervalSinceReferenceDate * FrameClock.fps)
            if frames.isEmpty {
                Text("🐾").font(.system(size: size * 0.6))
            } else {
                Image(decorative: frames[n % frames.count], scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: size, height: size)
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
                    Bubble(text: allDone ? "All done! See you tomorrow 💖" : "\(model.tried.count)/\(total) ❤️", small: true)
                        .padding(.bottom, 40)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.3), value: cheering || allDone)
        }
    }
}

struct Bubble: View {
    var text: String
    var small = false

    var body: some View {
        Text(text)
            .font(.system(size: small ? 13 : 15, weight: .semibold))
            .padding(.horizontal, small ? 12 : 16)
            .padding(.vertical, small ? 7 : 10)
            .background(
                RoundedRectangle(cornerRadius: 16).fill(Pastel.card)
                    .shadow(color: Pastel.peach.opacity(0.22), radius: 8, y: 3)
            )
            .overlay(alignment: .bottom) {
                Image(systemName: "triangle.fill")
                    .font(.system(size: 10))
                    .rotationEffect(.degrees(180))
                    .foregroundStyle(Pastel.card)
                    .offset(y: 7)
            }
            .fixedSize()
    }
}

struct BuddyCard: View {
    var title: String
    var picture: CGImage? = nil
    var emoji: String
    var subtitle: String? = nil
    var selected: Bool
    var dashed = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                if let picture {
                    Image(decorative: picture, scale: 1)
                        .resizable().aspectRatio(contentMode: .fit)
                        .frame(width: 40, height: 40)
                } else {
                    Text(emoji).font(.system(size: 30)).frame(height: 40)
                }
                Text(title).font(.system(size: 14, weight: .bold)).lineLimit(1)
                if let subtitle {
                    Text(subtitle).font(.system(size: 11)).foregroundStyle(Pastel.soft)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 92)
            .background(RoundedRectangle(cornerRadius: 18).fill(selected ? Pastel.blush : Pastel.card))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(selected ? Pastel.peach : Pastel.soft.opacity(dashed ? 0.45 : 0.12),
                                  style: StrokeStyle(lineWidth: selected ? 3 : 1.5, dash: dashed ? [6, 4] : []))
            )
            .shadow(color: Pastel.peach.opacity(selected ? 0.25 : 0.08), radius: 6, y: 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDown())
    }
}

struct Tip: View {
    var icon: String
    var text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Pastel.peachDeep)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Pastel.blush))
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Pastel.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
    }
}

/// Buttons sink a little while pressed.
struct PressDown: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .offset(y: configuration.isPressed ? 2 : 0)
            .animation(.spring(duration: 0.15), value: configuration.isPressed)
    }
}
