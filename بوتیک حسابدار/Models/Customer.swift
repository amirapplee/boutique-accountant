//
//  Customer.swift
//  بوتیک حسابدار
//

import Foundation
import SwiftData

@Model
final class Customer {
    var name: String
    var phone: String
    var dateAdded: Date
    var customerId = UUID()
    @Relationship(deleteRule: .cascade, inverse: \CustomerEntry.customer)
    var entries: [CustomerEntry] = []

    init(name: String, phone: String = "", dateAdded: Date = .now) {
        self.name = name
        self.phone = phone
        self.dateAdded = dateAdded
    }

    /// بدهی فعلی: مجموع نسیه‌ها منهای پرداخت‌ها
    var totalDebt: Double {
        entries.reduce(0.0) { acc, entry in
            entry.kind == .debt ? acc + entry.amount : acc - entry.amount
        }
    }

    var lastDebtDate: Date? {
        entries.filter { $0.kind == .debt }.map { $0.date }.max()
    }
}

@Model
final class CustomerEntry {
    var kindRaw: String
    var amount: Double
    var date: Date
    var note: String
    var customer: Customer?

    var kind: CustomerEntryKind {
        CustomerEntryKind(rawValue: kindRaw) ?? .debt
    }

    init(kind: CustomerEntryKind, amount: Double, date: Date = .now, note: String = "") {
        self.kindRaw = kind.rawValue
        self.amount = amount
        self.date = date
        self.note = note
    }
}

enum CustomerEntryKind: String, Codable {
    case debt
    case payment
}
