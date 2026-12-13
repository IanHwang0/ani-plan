import Foundation
import ServiceManagement
import StreakCore

/// "Open at login": ani-plan in the Mac's login items, so the planner and the pet are there
/// as soon as the Mac starts. It starts on (see `LoginItemDefault`); the gear menu and the
/// Appearance window turn it off and on, and so does System Settings > General > Login Items.
@MainActor
final class LoginItem: ObservableObject {
    static let shared = LoginItem()

    @Published private(set) var isOn = false
    /// Why the switch did not take, or that macOS is waiting for the user's OK.
    @Published private(set) var note: String?

    private init() { refresh() }

    /// Reads the state again: it can change in System Settings while ani-plan runs.
    func refresh() {
        let status = SMAppService.mainApp.status
        isOn = status == .enabled
        if status == .requiresApproval {
            note = "macOS is waiting for your OK in System Settings > General > Login Items."
        } else if note?.hasPrefix("macOS is waiting") == true {
            note = nil
        }
    }

    func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            note = nil
        } catch {
            note = "Couldn't change this: \(error.localizedDescription)"
        }
        refresh()
    }

    /// For `--login-item`: one word for the state.
    nonisolated static func describe(_ status: SMAppService.Status) -> String {
        switch status {
        case .enabled: "on"
        case .notRegistered: "off"
        case .requiresApproval: "waiting for approval in System Settings"
        case .notFound: "not found"
        @unknown default: "unknown"
        }
    }

    /// The first time ani-plan runs from an Applications folder, it turns this on once.
    static func applyDefaultOnce() {
        let defaults = UserDefaults.standard
        guard LoginItemDefault.shouldApply(alreadyApplied: defaults.bool(forKey: LoginItemDefault.appliedKey),
                                           bundlePath: Bundle.main.bundlePath,
                                           homeDirectory: NSHomeDirectory()) else { return }
        defaults.set(true, forKey: LoginItemDefault.appliedKey)
        if SMAppService.mainApp.status != .enabled {
            do { try SMAppService.mainApp.register() } catch {
                NSLog("StreakWidget: could not add to login items: %@", error.localizedDescription)
            }
        }
        shared.refresh()
    }
}
