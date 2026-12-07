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
    static let prompt = """
    متن زیر خروجی تشخیص متن روی گوشی از یک دفتر فروش دست‌نویس فارسی بوتیک پوشاک است. \
    خطوط فروش را تشخیص بده و برای هر خط یک مورد در JSON بده. \
    غلط‌های احتمالی OCR را با توجه به زمینه (نام اجناس پوشاک زنانه، اعداد و ارقام) اصلاح کن. \
    فقط و فقط یک JSON معتبر بده بدون هیچ توضیح اضافه با این ساختار: \
    {"items":[{"name":"نام جنس","quantity":تعداد,"amount":مبلغ کل خط به تومان,"confidence":"high یا low"}]} \
    اعداد فارسی را به عدد لاتین تبدیل کن. \
    اگر مقداری ناخوانا یا نامطمئن بود، بهترین حدس را بزن و confidence را "low" بگذار. \
    اگر مبلغی در متن نبود، ۰ بگذار و confidence را "low" بگذار.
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

    /// مرحله ۱: خواندن متن روی خود گوشی — سریع و بدون اینترنت
    static func recognizeTextOnDevice(image: UIImage) async throws -> String {
        try await DeviceOCR.recognizeText(in: image)
    }

    /// مرحله ۲: اصلاح و ساختاردهی متن با هوش مصنوعی (درخواست متنی سبک)
    static func analyzeText(_ ocrText: String) async throws -> [ScannedItem] {
        let content = try await AIClient.analyzeText(systemPrompt: prompt, userText: ocrText)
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

    /// جریان کامل: OCR روی گوشی + اصلاح با هوش مصنوعی
    static func analyze(image: UIImage) async throws -> [ScannedItem] {
        let text = try await recognizeTextOnDevice(image: image)
        return try await analyzeText(text)
    }
}
