import Foundation
import StreakCore
import UserNotifications

/// Posts the evening nudge through Notification Center, at most once per logical day.
@MainActor
final class ReminderNotifier {
    private let reminder: Reminder?
    private let defaults = UserDefaults.standard
    private let key = "reminderLastFired"
    private var checking = false
    private var warnedOff = false
    /// UNUserNotificationCenter needs a real app bundle; `swift run` has none.
    private let available = Bundle.main.bundleIdentifier != nil

    init(reminder: Reminder?) {
        self.reminder = reminder
        guard available, reminder != nil else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if !granted { NSLog("StreakWidget: notifications not allowed (\(error?.localizedDescription ?? "denied"))") }
        }
    }

    func check(now: Date, clock: DayClock, items: [DailyItem]) {
        guard available, let reminder else { return }
        let open = items.filter { !$0.done }
        let lastFired = defaults.string(forKey: key).flatMap { Day($0) }
        guard reminder.shouldFire(now: now, clock: clock, allDone: !items.isEmpty && open.isEmpty,
                                  itemCount: items.count, lastFired: lastFired) else { return }
        guard !checking else { return }
        checking = true
        let today = clock.day(for: now).description
        let title = "\(open.count) left today"
        let body = open.map(\.text).prefix(3).joined(separator: " · ")
        // Only count the day as reminded once the alert can actually be shown;
        // until notifications are allowed, keep trying on later ticks.
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status = settings.authorizationStatus
            let allowed = status == .authorized || status == .provisional
            DispatchQueue.main.async {
                self.checking = false
                guard allowed else {
                    if self.warnedOff { return }
                    self.warnedOff = true
                    NSLog("StreakWidget: reminder due but notifications are off (status \(status.rawValue))")
                    return
                }
                self.defaults.set(today, forKey: self.key)
                Self.post(title: title, body: body)
            }
        }
    }

    private nonisolated static func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: "streak-reminder", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { NSLog("StreakWidget: reminder failed: \(error.localizedDescription)") }
        }
    }
}
