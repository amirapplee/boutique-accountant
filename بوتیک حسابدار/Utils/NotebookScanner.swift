//
//  NotebookScanner.swift
//  بوتیک حسابدار
//

import Foundation
import UIKit

enum ScanError: LocalizedError {
    case missingKey
    case encoding
    case badResponse
    case service(String)

    var errorDescription: String? {
        switch self {
        case .missingKey: return "هیچ سرویس هوش مصنوعی تنظیم نشده است"
        case .encoding: return "ذخیره عکس ناموفق بود"
        case .badResponse: return "پاسخ نامعتبر از سرویس هوش مصنوعی"
        case .service(let message): return message
        }
    }
}

struct ScannedItem: Identifiable, Equatable {
    var id = UUID()
    var name: String
    var quantity: Int
    var amount: Double
    var confidence: String
    var confirmed: Bool = true

    var isUncertain: Bool { confidence == "low" }
}

enum NotebookScanner {
    private static let prompt = """
    این عکس از یک دفتر فروش دست‌نویس فارسی برای بوتیک پوشاک است. \
    جدول یا خطوط فروش را بخوان و برای هر خط فروش یک مورد خروجی بده. \
    فقط و فقط یک JSON معتبر بده بدون هیچ توضیح اضافه با این ساختار: \
    {"items":[{"name":"نام جنس","quantity":تعداد,"amount":مبلغ کل خط به تومان,"confidence":"high یا low"}]} \
    اعداد ممکن است با رقم فارسی نوشته شده باشند؛ آن‌ها را به عدد صحیح لاتین تبدیل کن. \
    اگر مقداری ناخوانا یا نامطمئن بود، بهترین حدس را بزن و confidence را "low" بگذار. \
    اگر مقدار مبلغ در دفتر نوشته نشده، آن را ۰ بگذار و confidence را "low" بگذار.
    """

    private struct ItemDTO: Codable {
        let name: String
        let quantity: Int
        let amount: Double
        let confidence: String?
    }

    private struct PayloadDTO: Codable {
        let items: [ItemDTO]
    }

    static func analyze(image: UIImage) async throws -> [ScannedItem] {
        guard let jpeg = ImageStore.jpegData(from: image) else {
            throw ScanError.encoding
        }
        let base64 = jpeg.base64EncodedString()
        let content = try await AIClient.analyzeImage(base64JPEG: base64, prompt: prompt)
        let payload = try JSONDecoder().decode(PayloadDTO.self, from: Data(content.utf8))
        return payload.items.map { dto in
            ScannedItem(
                name: dto.name,
                quantity: max(1, dto.quantity),
                amount: dto.amount,
                confidence: dto.confidence ?? "high"
            )
        }
    }
}
