import SwiftUI
import UserNotifications

@main
struct ItadakiTaskApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = ReminderPresenter.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// iOS hides an app's own reminders while it is open unless the app asks to show them.
final class ReminderPresenter: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = ReminderPresenter()

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
