//
//  Product.swift
//  بوتیک حسابدار
//

import Foundation
import SwiftData

@Model
final class Product {
    var name: String
    var category: String
    var code: String
    var buyPrice: Double
    var sellPrice: Double
    var stock: Int
    var dateAdded: Date
    var productId = UUID()
    var photoData: Data? = nil

    init(name: String,
         category: String = "",
         code: String = "",
         buyPrice: Double = 0,
         sellPrice: Double = 0,
         stock: Int = 0,
         dateAdded: Date = .now,
         photoData: Data? = nil) {
        self.name = name
        self.category = category
        self.code = code
        self.buyPrice = buyPrice
        self.sellPrice = sellPrice
        self.stock = stock
        self.dateAdded = dateAdded
        self.photoData = photoData
    }

    var unitProfit: Double { sellPrice - buyPrice }

    var subtitle: String {
        var parts: [String] = []
        if !category.isEmpty { parts.append(category) }
        if !code.isEmpty { parts.append("کد \(code)") }
        return parts.joined(separator: " • ")
    }

    var stockState: StockState {
        if stock == 0 { return .out }
        if stock <= 3 { return .low }
        return .ok
    }
}

enum StockState {
    case ok, low, out
}
