//
//  DeviceOCR.swift
//  بوتیک حسابدار
//

import Foundation
import UIKit
import Vision

/// تشخیص متن روی خود گوشی با چارچوب Vision — سریع و بدون نیاز به اینترنت
enum DeviceOCR {
    static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw ScanError.encoding
        }
        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            do {
                request.recognitionLanguages = ["fa-IR", "ar-SA"]
            } catch {
                request.recognitionLanguages = ["ar-SA"]
            }
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                    let lines = (request.results as? [VNRecognizedTextObservation])?
                        .compactMap { $0.topCandidates(1).first?.string } ?? []
                    continuation.resume(returning: lines.joined(separator: "\n"))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
