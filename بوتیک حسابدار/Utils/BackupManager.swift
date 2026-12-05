//
//  BackupManager.swift
//  بوتیک حسابدار
//

import Foundation
import SwiftData

// MARK: - ساختار فایل پشتیبان

struct BackupPayload: Codable {
    var version: Int
    var createdAt: Date
    var transactions: [BackupTransaction]
    var products: [BackupProduct]
    var customers: [BackupCustomer]
    var checks: [BackupCheck]
    var bankSms: [BackupBankSms]
}

struct BackupTransaction: Codable {
    var kind: String
    var amount: Double
    var title: String
    var category: String
    var date: Date
    var note: String
    var quantity: Int
    var productRef: UUID?
    var checkRef: UUID?
}

struct BackupProduct: Codable {
    var name: String
    var category: String
    var code: String
    var buyPrice: Double
    var sellPrice: Double
    var stock: Int
    var dateAdded: Date
    var productId: UUID
    var photoData: Data?
}

struct BackupCustomer: Codable {
    var name: String
    var phone: String
    var dateAdded: Date
    var customerId: UUID?
    var entries: [BackupEntry]
}

struct BackupEntry: Codable {
    var kind: String
    var amount: Double
    var date: Date
    var note: String
}

struct BackupCheck: Codable {
    var checkId: UUID
    var payee: String
    var amount: Double
    var bank: String
    var checkNumber: String
    var dueDate: Date
    var isPaid: Bool
    var paidAt: Date?
}

struct BackupBankSms: Codable {
    var bank: String
    var isDeposit: Bool
    var amount: Double
    var account: String
    var smsText: String
    var receivedAt: Date
    var isConfirmed: Bool
    var confirmedAt: Date?
}

struct RestoreCounts {
    var transactions = 0
    var products = 0
    var customers = 0
    var checks = 0
    var bankSms = 0
}

// MARK: - ساخت و بازگردانی

enum BackupManager {

    static func buildPayload(transactions: [Transaction],
                             products: [Product],
                             customers: [Customer],
                             checks: [Check],
                             bankSms: [BankSms]) -> BackupPayload {
        BackupPayload(
            version: 1,
            createdAt: Date.now,
            transactions: transactions.map { t in
                BackupTransaction(kind: t.kindRaw, amount: t.amount, title: t.title,
                                  category: t.category, date: t.date, note: t.note,
                                  quantity: t.quantity, productRef: t.productRef, checkRef: t.checkRef)
            },
            products: products.map { p in
                BackupProduct(name: p.name, category: p.category, code: p.code,
                              buyPrice: p.buyPrice, sellPrice: p.sellPrice, stock: p.stock,
                              dateAdded: p.dateAdded, productId: p.productId, photoData: p.photoData)
            },
            customers: customers.map { c in
                BackupCustomer(name: c.name, phone: c.phone, dateAdded: c.dateAdded,
                               customerId: c.customerId,
                               entries: c.entries.map { e in
                                   BackupEntry(kind: e.kindRaw, amount: e.amount, date: e.date, note: e.note)
                               })
            },
            checks: checks.map { c in
                BackupCheck(checkId: c.checkId, payee: c.payee, amount: c.amount, bank: c.bank,
                            checkNumber: c.checkNumber, dueDate: c.dueDate, isPaid: c.isPaid, paidAt: c.paidAt)
            },
            bankSms: bankSms.map { s in
                BackupBankSms(bank: s.bank, isDeposit: s.isDeposit, amount: s.amount, account: s.account,
                              smsText: s.smsText, receivedAt: s.receivedAt,
                              isConfirmed: s.isConfirmed, confirmedAt: s.confirmedAt)
            }
        )
    }

    static func export(payload: BackupPayload) throws -> URL {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(payload)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        let stamp = formatter.string(from: payload.createdAt)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("boutique-backup-\(stamp).json")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func restore(from url: URL, context: ModelContext) throws -> RestoreCounts {
        let secured = url.startAccessingSecurityScopedResource()
        defer {
            if secured { url.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(BackupPayload.self, from: data)

        deleteAll(context: context)

        for t in payload.transactions {
            context.insert(Transaction(kind: TransactionKind(rawValue: t.kind) ?? .expense,
                                       amount: t.amount, title: t.title,
                                       category: t.category, date: t.date, note: t.note,
                                       quantity: t.quantity, productRef: t.productRef, checkRef: t.checkRef))
        }
        for p in payload.products {
            let product = Product(name: p.name, category: p.category, code: p.code,
                                  buyPrice: p.buyPrice, sellPrice: p.sellPrice, stock: p.stock,
                                  dateAdded: p.dateAdded, photoData: p.photoData)
            product.productId = p.productId
            context.insert(product)
        }
        for c in payload.customers {
            let customer = Customer(name: c.name, phone: c.phone, dateAdded: c.dateAdded)
            if let id = c.customerId {
                customer.customerId = id
            }
            for e in c.entries {
                let entry = CustomerEntry(kind: CustomerEntryKind(rawValue: e.kind) ?? .debt,
                                          amount: e.amount, date: e.date, note: e.note)
                entry.customer = customer
                context.insert(entry)
            }
            context.insert(customer)
        }
        for c in payload.checks {
            let check = Check(payee: c.payee, amount: c.amount, bank: c.bank,
                              checkNumber: c.checkNumber, dueDate: c.dueDate)
            check.checkId = c.checkId
            check.isPaid = c.isPaid
            check.paidAt = c.paidAt
            context.insert(check)
        }
        for s in payload.bankSms {
            let sms = BankSms(bank: s.bank, isDeposit: s.isDeposit, amount: s.amount,
                              account: s.account, smsText: s.smsText, receivedAt: s.receivedAt)
            sms.isConfirmed = s.isConfirmed
            sms.confirmedAt = s.confirmedAt
            context.insert(sms)
        }
        try? context.save()

        return RestoreCounts(transactions: payload.transactions.count,
                             products: payload.products.count,
                             customers: payload.customers.count,
                             checks: payload.checks.count,
                             bankSms: payload.bankSms.count)
    }

    static func deleteAll(context: ModelContext) {
        try? context.delete(model: Transaction.self)
        try? context.delete(model: Product.self)
        try? context.delete(model: Customer.self)
        try? context.delete(model: Check.self)
        try? context.delete(model: BankSms.self)
        try? context.save()
    }
}
