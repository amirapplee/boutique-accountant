//
//  CheckReminder.swift
//  بوتیک حسابدار
//

import Foundation
import UserNotifications

enum CheckReminder {
    /// تعداد روز قبل از سررسید که یادآوری ارسال می‌شود (قابل تنظیم در تنظیمات)
    static var daysBefore: Int {
        let stored = UserDefaults.standard.integer(forKey: "checkReminderDays")
        return stored == 0 ? 3 : stored
    }

    static func clearAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// نوتیفیکیشن محلی چند روز قبل از سررسید هر چک پاس‌نشده
    static func rescheduleAll(checks: [Check]) async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return }

        center.removeAllPendingNotificationRequests()

        for check in checks where !check.isPaid {
            guard let days = check.daysRemaining, days >= 0 else { continue }

            var target = Calendar.current.date(byAdding: .day, value: -daysBefore, to: check.dueDate) ?? check.dueDate
            if target < Date.now {
                // چک نزدیک سررسید است: یادآوری فردا صبح
                target = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)) ?? target
            }

            let dayComps = Calendar.current.dateComponents([.year, .month, .day], from: target)
            var full = DateComponents()
            full.year = dayComps.year
            full.month = dayComps.month
            full.day = dayComps.day
            full.hour = 9
            full.minute = 0

            let content = UNMutableNotificationContent()
            content.title = "یادآوری سررسید چک"
            content.body = "چک \(Fmt.money(check.amount)) تومانی به \(check.payee) به‌زودی سررسید می‌شود"
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: full, repeats: false)
            let request = UNNotificationRequest(
                identifier: "check-\(check.checkId.uuidString)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }
}
