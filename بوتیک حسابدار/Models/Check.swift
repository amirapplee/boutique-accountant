//
//  Check.swift
//  بوتیک حسابدار
//

import Foundation
import SwiftData

@Model
final class Check {
    var checkId = UUID()
    var payee: String
    var amount: Double
    var bank: String
    var checkNumber: String
    var dueDate: Date
    var isPaid: Bool = false
    var paidAt: Date? = nil

    init(payee: String,
         amount: Double,
         bank: String = "",
         checkNumber: String = "",
         dueDate: Date) {
        self.payee = payee
        self.amount = amount
        self.bank = bank
        self.checkNumber = checkNumber
        self.dueDate = dueDate
    }

    /// روزهای مانده تا سررسید (منفی یعنی گذشته)
    var daysRemaining: Int? {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let due = cal.startOfDay(for: dueDate)
        return cal.dateComponents([.day], from: today, to: due).day
    }

    var isDueSoon: Bool {
        if isPaid { return false }
        guard let days = daysRemaining else { return false }
        return days >= 0 && days <= 7
    }
}
