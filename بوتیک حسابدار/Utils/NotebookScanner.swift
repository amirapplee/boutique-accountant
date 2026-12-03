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
        case .missingKey: return "کلید هوش مصنوعی تنظیم نشده است"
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

    private struct ChatResponse: Codable {
        struct Message: Codable { let content: String }
        struct Choice: Codable { let message: Message }
        let choices: [Choice]
    }

    static func analyze(image: UIImage) async throws -> [ScannedItem] {
        guard let key = ApiKeyManager.shared.get(key: "AI_VISION_API_KEY"), !key.isEmpty else {
            throw ScanError.missingKey
        }
        guard let jpeg = image.jpegData(compressionQuality: 0.6) else {
            throw ScanError.encoding
        }
        let base64 = jpeg.base64EncodedString()

        let body: [String: Any] = [
            "model": "gpt-4o",
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "text", "text": prompt],
                    ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64)"]]
                ]
            ]],
            "response_format": ["type": "json_object"],
            "max_tokens": 2000
        ]

        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let detail = String(data: data, encoding: .utf8) ?? ""
            throw ScanError.service("خطای سرویس (\(http.statusCode)) \(detail.prefix(140))")
        }

        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chat.choices.first?.message.content else {
            throw ScanError.badResponse
        }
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
