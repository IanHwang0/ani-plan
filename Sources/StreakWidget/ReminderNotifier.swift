import Foundation
import StreakCore
import UserNotifications

/// Posts the evening nudge through Notification Center, at most once per logical day.
@MainActor
final class ReminderNotifier {
    private let reminder: Reminder?
    private let defaults = UserDefaults.standard
    private let key = "reminderLastFired"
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
        defaults.set(clock.day(for: now).description, forKey: key)

        let content = UNMutableNotificationContent()
        content.title = "\(open.count) left today"
        content.body = open.map(\.text).prefix(3).joined(separator: " · ")
        content.sound = .default
        let request = UNNotificationRequest(identifier: "streak-reminder", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { NSLog("StreakWidget: reminder failed: \(error.localizedDescription)") }
        }
    }
}
