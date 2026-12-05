//
//  DebtReminder.swift
//  بوتیک حسابدار
//

import Foundation
import UserNotifications

enum DebtReminder {

    /// فاصله یادآوری به روز (قابل تنظیم در تنظیمات، پیش‌فرض هفتگی)
    static var intervalDays: Int {
        let stored = UserDefaults.standard.integer(forKey: "debtReminderDays")
        return stored == 0 ? 7 : stored
    }

    /// آخرین فعالیت مشتری (آخرین نسیه یا پرداخت)
    static func lastActivity(of customer: Customer) -> Date? {
        let dates = customer.entries.map { $0.date }
        return dates.max() ?? customer.dateAdded
    }

    /// مشتریانی که بدهی دارند و از آخرین فعالیتشان بیشتر از فاصله یادآوری گذشته،
    /// مرتب بر اساس قدیمی‌ترین فعالیت
    static func overdueCustomers(_ customers: [Customer]) -> [Customer] {
        customers
            .filter { c in
                c.totalDebt > 0 && daysSince(lastActivity(of: c)) >= intervalDays
            }
            .sorted { (lastActivity(of: $0) ?? .distantPast) < (lastActivity(of: $1) ?? .distantPast) }
    }

    static func daysSince(_ date: Date?) -> Int {
        guard let date else { return .max }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: .now)).day ?? 0
    }

    /// نوتیفیکیشن محلی تکرارشونده برای هر مشتری بدهکار معوق
    static func rescheduleAll(customers: [Customer]) async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return }

        // حذف یادآوری‌های قبلی بدهی (نه یادآوری چک‌ها)
        let pending = await center.pendingNotificationRequests()
        let debtIds = pending.filter { $0.identifier.hasPrefix("debt-") }.map { $0.identifier }
        if !debtIds.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: debtIds)
        }

        for customer in overdueCustomers(customers) {
            let content = UNMutableNotificationContent()
            content.title = "یادآوری بدهی مشتری"
            content.body = "بدهی \(Fmt.money(customer.totalDebt)) تومانی \(customer.name) به تعویق افتاده است"
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: TimeInterval(max(1, intervalDays) * 86400),
                repeats: true
            )
            let request = UNNotificationRequest(
                identifier: "debt-\(customer.customerId.uuidString)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }
}
