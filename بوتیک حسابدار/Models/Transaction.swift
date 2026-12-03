//
//  Transaction.swift
//  بوتیک حسابدار
//

import Foundation
import SwiftData

enum TransactionKind: String, Codable, CaseIterable, Identifiable {
    case sale
    case purchase
    case expense

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sale: return "فروش"
        case .purchase: return "خرید جنس"
        case .expense: return "هزینه"
        }
    }

    var iconName: String {
        switch self {
        case .sale: return "bag.fill"
        case .purchase: return "shippingbox.fill"
        case .expense: return "receipt.fill"
        }
    }

    var isIncome: Bool { self == .sale }
}

@Model
final class Transaction {
    var kindRaw: String
    var amount: Double
    var title: String
    var category: String
    var date: Date
    var note: String
    var quantity: Int = 1
    var productRef: UUID? = nil
    var checkRef: UUID? = nil

    var kind: TransactionKind {
        TransactionKind(rawValue: kindRaw) ?? .expense
    }

    init(kind: TransactionKind,
         amount: Double,
         title: String,
         category: String = "سایر",
         date: Date = .now,
         note: String = "",
         quantity: Int = 1,
         productRef: UUID? = nil,
         checkRef: UUID? = nil) {
        self.kindRaw = kind.rawValue
        self.amount = amount
        self.title = title
        self.category = category
        self.date = date
        self.note = note
        self.quantity = quantity
        self.productRef = productRef
        self.checkRef = checkRef
    }
}
