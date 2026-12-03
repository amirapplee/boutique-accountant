//
//  BankSms.swift
//  بوتیک حسابدار
//

import Foundation
import SwiftData

@Model
final class BankSms {
    var bank: String
    var isDeposit: Bool
    var amount: Double
    var account: String
    var smsText: String
    var receivedAt: Date
    var isConfirmed: Bool = false
    var confirmedAt: Date? = nil

    init(bank: String,
         isDeposit: Bool,
         amount: Double,
         account: String,
         smsText: String,
         receivedAt: Date) {
        self.bank = bank
        self.isDeposit = isDeposit
        self.amount = amount
        self.account = account
        self.smsText = smsText
        self.receivedAt = receivedAt
    }
}

struct BankSmsPayload: Codable {
    var bank: String
    var isDeposit: Bool
    var amount: Double
    var account: String
    var smsText: String
    var receivedAt: Date
}

enum BankSmsStore {
    static let suiteName = "group.com.boutique.accountant.shared"
    static let pendingKey = "pendingBankSms"

    /// Reads SMS payloads the share extension queued in the shared App Group
    /// and turns them into reviewable records, then clears the queue.
    static func importPending(context: ModelContext) {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let data = defaults.data(forKey: pendingKey),
              let list = try? JSONDecoder().decode([BankSmsPayload].self, from: data) else {
            return
        }
        for payload in list {
            let descriptor = FetchDescriptor<BankSms>(
                predicate: #Predicate { sms in
                    sms.receivedAt == payload.receivedAt
                        && sms.amount == payload.amount
                        && sms.bank == payload.bank
                }
            )
            let count = (try? context.fetchCount(descriptor)) ?? 0
            if count == 0 {
                context.insert(
                    BankSms(bank: payload.bank,
                            isDeposit: payload.isDeposit,
                            amount: payload.amount,
                            account: payload.account,
                            smsText: payload.smsText,
                            receivedAt: payload.receivedAt)
                )
            }
        }
        defaults.removeObject(forKey: pendingKey)
    }
}
