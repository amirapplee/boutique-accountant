//
//  ImageStore.swift
//  بوتیک حسابدار
//

import SwiftUI
import UIKit

enum ImageStore {
    /// downscales and compresses a photo for storage in SwiftData
    static func jpegData(from image: UIImage, maxDimension: CGFloat = 800) -> Data? {
        let scaled = downscale(image, maxDimension: maxDimension)
        return scaled.jpegData(compressionQuality: 0.5)
    }

    static func downscale(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension, maxSide > 0 else { return image }
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    static func image(from data: Data?) -> UIImage? {
        guard let data else { return nil }
        return UIImage(data: data)
    }
}

/// نمای عکس جنس: اگر عکس داشته باشد عکس، وگرنه آیکون رنگی
struct ProductPhoto: View {
    let product: Product

    var body: some View {
        Group {
            if let image = ImageStore.image(from: product.photoData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Color.cardPink
                    Image(systemName: "tshirt")
                        .font(.system(size: 26))
                        .foregroundStyle(Color.roseDark.opacity(0.7))
                }
            }
        }
    }
}
