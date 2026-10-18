//
//  ReminderScheduler.swift
//  RecoveryJournal
//

import Foundation
import UserNotifications

enum ReminderScheduler {
    static let gapDays = 2
    static let defaultHour = 19
    static let earliestHour = 9
    static let latestHour = 21

    static let actionKey = "action"
    static let newEntryAction = "newEntry"

    private static let identifier = "missed-entry-reminder"

    static func usualHour(from entries: [RecoveryEntry]) -> Int {
        let recent = entries.sorted { first, second in first.createdAt > second.createdAt }.prefix(14)
        if recent.count < 3 {
            return defaultHour
        }

        var hours: [Int] = []
        for entry in recent {
            hours.append(Calendar.current.component(.hour, from: entry.createdAt))
        }
        hours.sort()

        let middle = hours[hours.count / 2]
        return min(max(middle, earliestHour), latestHour)
    }

    static func reminderDate(for entries: [RecoveryEntry], now: Date = Date()) -> Date? {
        guard let lastDay = entries.map({ entry in entry.date }).max() else {
            return nil
        }

        let calendar = Calendar.current
        guard let dueDay = calendar.date(byAdding: .day, value: gapDays, to: calendar.startOfDay(for: lastDay)),
              var due = calendar.date(bySettingHour: usualHour(from: entries), minute: 0, second: 0, of: dueDay) else {
            return nil
        }

        while due <= now {
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: due) else {
                return nil
            }
            due = nextDay
        }
        return due
    }

    static func reschedule(entries: [RecoveryEntry], enabled: Bool) async {
        let centre = UNUserNotificationCenter.current()
        centre.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard enabled,
              await centre.notificationSettings().authorizationStatus == .authorized,
              let date = reminderDate(for: entries),
              let lastDay = entries.map({ entry in entry.date }).max() else {
            return
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE d MMMM"

        let content = UNMutableNotificationContent()
        content.title = "How has your recovery been?"
        content.body = "Nothing has been recorded since \(formatter.string(from: lastDay)). A quick entry keeps your next summary complete."
        content.sound = .default
        content.userInfo = [actionKey: newEntryAction]

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        try? await centre.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    static func requestPermission() async -> Bool {
        let centre = UNUserNotificationCenter.current()
        let status = await centre.notificationSettings().authorizationStatus

        if status == .authorized || status == .provisional {
            return true
        }
        if status == .denied {
            return false
        }
        return (try? await centre.requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
