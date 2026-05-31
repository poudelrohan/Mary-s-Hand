import UserNotifications

enum NotificationManager {

    // MARK: - Request Permission

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error {
                print("Notification permission error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Expiration Warning (24h before)

    static func scheduleExpirationWarning(for item: FoodItem) {
        guard let expirationDate = item.expirationDate else { return }

        guard let triggerDate = Calendar.current.date(byAdding: .hour, value: -24, to: expirationDate) else { return }
        guard triggerDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Item Expiring Soon"
        content.body = "\(item.title) expires tomorrow!"
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(
            identifier: "expiration-\(item.id.uuidString)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                print("Failed to schedule expiration notification: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Event Reminder (2h before)

    static func scheduleEventReminder(for event: VolunteerEvent) {
        guard let triggerDate = Calendar.current.date(byAdding: .hour, value: -2, to: event.eventDate) else { return }
        guard triggerDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Event Reminder"
        content.body = "\(event.title) starts in 2 hours!"
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(
            identifier: "event-\(event.id.uuidString)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                print("Failed to schedule event notification: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Cancel

    static func cancelNotification(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
