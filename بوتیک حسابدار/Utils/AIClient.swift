//
//  AIClient.swift
//  بوتیک حسابدار
//

import Foundation
import UIKit

// MARK: - ارائه‌دهنده‌های هوش مصنوعی

enum AIProviderKind: String, Codable, CaseIterable, Identifiable {
    case openai
    case gemini
    case anthropic
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .openai: return "OpenAI"
        case .gemini: return "Google Gemini"
        case .anthropic: return "Anthropic Claude"
        case .custom: return "سازگار با OpenAI (سفارشی)"
        }
    }

    var defaultModel: String {
        switch self {
        case .openai: return "gpt-4o"
        case .gemini: return "gemini-3.8-flash"
        case .anthropic: return "claude-sonnet-4-20250514"
        case .custom: return ""
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .openai: return "https://api.openai.com/v1"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta"
        case .anthropic: return "https://api.anthropic.com"
        case .custom: return ""
        }
    }
}

struct AIProvider: Codable, Identifiable, Equatable {
    var id = UUID()
    var kind: AIProviderKind
    var apiKey: String
    var model: String
    var baseURL: String

    var displayName: String { kind.displayName }

    static func make(kind: AIProviderKind) -> AIProvider {
        AIProvider(kind: kind,
                   apiKey: "",
                   model: kind.defaultModel,
                   baseURL: kind.defaultBaseURL)
    }
}

// MARK: - ذخیره‌سازی ارائه‌دهنده‌ها

enum AIProviderStore {
    private static let listKey = "aiProviders"
    private static let activeKey = "aiActiveProviderID"

    static var providers: [AIProvider] {
        get {
            guard let data = UserDefaults.standard.data(forKey: listKey),
                  let list = try? JSONDecoder().decode([AIProvider].self, from: data) else {
                return []
            }
            return list
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(data, forKey: listKey)
            }
        }
    }

    static var activeID: UUID? {
        get {
            guard let raw = UserDefaults.standard.string(forKey: activeKey) else { return nil }
            return UUID(uuidString: raw)
        }
        set {
            UserDefaults.standard.set(newValue?.uuidString, forKey: activeKey)
        }
    }

    static var active: AIProvider? {
        let list = providers
        if let id = activeID, let p = list.first(where: { $0.id == id }) {
            return p
        }
        return list.first
    }

    /// کلید قدیمی AI_VISION_API_KEY را به یک ارائه‌دهنده OpenAI تبدیل می‌کند
    static func migrateIfNeeded() {
        guard providers.isEmpty,
              let legacy = ApiKeyManager.shared.get(key: "AI_VISION_API_KEY"),
              !legacy.isEmpty else {
            return
        }
        var provider = AIProvider.make(kind: .openai)
        provider.apiKey = legacy
        providers = [provider]
        activeID = provider.id
    }
}

// MARK: - کلاینت یکپارچه تحلیل تصویر

enum AIClient {

    /// متن JSON خروجی مدل بینایی را برای هر ارائه‌دهنده فعال برمی‌گرداند
    static func analyzeImage(base64JPEG: String, prompt: String) async throws -> String {
        guard let provider = AIProviderStore.active, !provider.apiKey.isEmpty else {
            throw ScanError.missingKey
        }
        switch provider.kind {
        case .openai, .custom:
            return try await openAIChat(provider: provider, prompt: prompt, base64JPEG: base64JPEG)
        case .gemini:
            return try await geminiVision(provider: provider, prompt: prompt, base64JPEG: base64JPEG)
        case .anthropic:
            return try await anthropicVision(provider: provider, prompt: prompt, base64JPEG: base64JPEG)
        }
    }

    /// تحلیل متنی سبک و سریع (برای اصلاح خروجی OCR روی دستگاه)
    static func analyzeText(systemPrompt: String, userText: String) async throws -> String {
        guard let provider = AIProviderStore.active, !provider.apiKey.isEmpty else {
            throw ScanError.missingKey
        }
        let combined = systemPrompt + "\n\n--- متن OCR ---\n" + userText
        switch provider.kind {
        case .openai, .custom:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/chat/completions")
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60
            request.setValue("Bearer \(provider.apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "model": provider.model,
                "response_format": ["type": "json_object"],
                "max_tokens": 1500,
                "messages": [["role": "user", "content": combined]],
            ])
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            let chat = try JSONDecoder().decode(ChatEnvelope.self, from: data)
            guard let content = chat.choices.first?.message.content else {
                throw ScanError.badResponse
            }
            return content
        case .gemini:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/models/\(provider.model):generateContent?key=\(provider.apiKey)")
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "contents": [["parts": [["text": combined]]]],
                "generationConfig": ["response_mime_type": "application/json"],
            ])
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            let decoded = try JSONDecoder().decode(GeminiEnvelope.self, from: data)
            let text = decoded.candidates.first?.content.parts.compactMap { $0.text }.joined()
            guard let text, !text.isEmpty else { throw ScanError.badResponse }
            return text
        case .anthropic:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/v1/messages")
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60
            request.setValue(provider.apiKey, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "model": provider.model,
                "max_tokens": 1500,
                "messages": [["role": "user", "content": combined]],
            ])
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            let decoded = try JSONDecoder().decode(AnthropicEnvelope.self, from: data)
            guard let text = decoded.content.first?.text else { throw ScanError.badResponse }
            return text
        }
    }

    /// فهرست مدل‌های در دسترس سرویس (OpenAI، سازگار با OpenAI و Gemini)
    static func listModels(_ provider: AIProvider) async throws -> [String] {
        if provider.apiKey.isEmpty {
            throw ScanError.missingKey
        }
        switch provider.kind {
        case .anthropic:
            throw ScanError.service("این سرویس فهرست مدل‌ها ندارد؛ نام مدل را دستی وارد کنید")
        case .openai, .custom:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/models")
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 30
            request.setValue("Bearer \(provider.apiKey)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = obj["data"] as? [[String: Any]] else {
                throw ScanError.badResponse
            }
            let ids = list.compactMap { $0["id"] as? String }.sorted()
            guard !ids.isEmpty else { throw ScanError.badResponse }
            return ids
        case .gemini:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/models?key=\(provider.apiKey)")
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 30
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = obj["models"] as? [[String: Any]] else {
                throw ScanError.badResponse
            }
            let names = list.compactMap { entry -> String? in
                guard let name = entry["name"] as? String else { return nil }
                let methods = entry["supportedGenerationMethods"] as? [String] ?? []
                if !methods.isEmpty && !methods.contains("generateContent") {
                    return nil
                }
                return name.hasPrefix("models/") ? String(name.dropFirst("models/".count)) : name
            }.sorted()
            guard !names.isEmpty else { throw ScanError.badResponse }
            return names
        }
    }

    /// تست اتصال: پیام کوتاه به سرویس می‌فرستد و پیام نتیجه برمی‌گرداند
    static func testConnection(_ provider: AIProvider) async throws -> String {
        if provider.apiKey.isEmpty {
            throw ScanError.missingKey
        }
        switch provider.kind {
        case .openai, .custom:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/chat/completions")
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 30
            request.setValue("Bearer \(provider.apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "model": provider.model,
                "messages": [["role": "user", "content": "ping"]],
                "max_tokens": 5,
            ])
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            return "اتصال برقرار است"
        case .gemini:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/models?key=\(provider.apiKey)")
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 30
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            let count = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])
                .flatMap { $0["models"] as? [[String: Any]] }?.count ?? 0
            return "اتصال برقرار است (\(Fmt.fa(String(count))) مدل در دسترس)"
        case .anthropic:
            let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                                  path: "/v1/messages")
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 30
            request.setValue(provider.apiKey, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "model": provider.model,
                "max_tokens": 8,
                "messages": [["role": "user", "content": "ping"]],
            ])
            let (data, response) = try await URLSession.shared.data(for: request)
            try throwIfBad(response, data: data)
            return "اتصال برقرار است"
        }
    }

    // MARK: بازوی هر سرویس

    private static func openAIChat(provider: AIProvider, prompt: String, base64JPEG: String) async throws -> String {
        let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                              path: "/chat/completions")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("Bearer \(provider.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": provider.model,
            "response_format": ["type": "json_object"],
            "max_tokens": 2000,
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "text", "text": prompt],
                    ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64JPEG)"]],
                ],
            ]],
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        try throwIfBad(response, data: data)
        let chat = try JSONDecoder().decode(ChatEnvelope.self, from: data)
        guard let content = chat.choices.first?.message.content else {
            throw ScanError.badResponse
        }
        return content
    }

    private static func geminiVision(provider: AIProvider, prompt: String, base64JPEG: String) async throws -> String {
        let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                              path: "/models/\(provider.model):generateContent?key=\(provider.apiKey)")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "contents": [[
                "parts": [
                    ["text": prompt],
                    ["inline_data": ["mime_type": "image/jpeg", "data": base64JPEG]],
                ],
            ]],
            "generationConfig": ["response_mime_type": "application/json"],
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        try throwIfBad(response, data: data)
        let decoded = try JSONDecoder().decode(GeminiEnvelope.self, from: data)
        let text = decoded.candidates.first?.content.parts.compactMap { $0.text }.joined()
        guard let text, !text.isEmpty else {
            throw ScanError.badResponse
        }
        return text
    }

    private static func anthropicVision(provider: AIProvider, prompt: String, base64JPEG: String) async throws -> String {
        let url = try makeURL(base: provider.baseURL.isEmpty ? provider.kind.defaultBaseURL : provider.baseURL,
                              path: "/v1/messages")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue(provider.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": provider.model,
            "max_tokens": 2000,
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": base64JPEG]],
                    ["type": "text", "text": prompt],
                ],
            ]],
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        try throwIfBad(response, data: data)
        let decoded = try JSONDecoder().decode(AnthropicEnvelope.self, from: data)
        guard let text = decoded.content.first?.text else {
            throw ScanError.badResponse
        }
        return text
    }

    // MARK: کمک‌ها

    private static func makeURL(base: String, path: String) throws -> URL {
        var trimmed = base.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        guard let url = URL(string: trimmed + path) else {
            throw ScanError.badResponse
        }
        return url
    }

    private static func throwIfBad(_ response: URLResponse, data: Data) throws {
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let detail = String(data: data, encoding: .utf8) ?? ""
            let isHTML = detail.contains("<!DOCTYPE") || detail.contains("<html")
            let shown = isHTML
                ? "سرور به‌جای پاسخ، صفحه HTML برگرداند (خطای سرور واسط یا قطعی موقت — کمی بعد دوباره تلاش کنید)"
                : String(detail.prefix(220))
            throw ScanError.service("خطای سرویس (\(http.statusCode)): \(shown)")
        }
    }

    private struct ChatEnvelope: Codable {
        struct Message: Codable { let content: String }
        struct Choice: Codable { let message: Message }
        let choices: [Choice]
    }

    private struct GeminiEnvelope: Codable {
        struct Part: Codable { let text: String? }
        struct Content: Codable { let parts: [Part] }
        struct Candidate: Codable { let content: Content }
        let candidates: [Candidate]
    }

    private struct AnthropicEnvelope: Codable {
        struct Block: Codable { let text: String? }
        let content: [Block]
    }
}
