//
//  GalleryPickerButton.swift
//  بوتیک حسابدار
//

import SwiftUI
import PhotosUI

/// دکمه انتخاب عکس از گالری، برای همه جاهایی که دوربین فراخوانده می‌شود
struct GalleryPickerButton: View {
    let onImage: (UIImage) -> Void

    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $pickerItem, matching: .images) {
            HStack(spacing: 6) {
                Image(systemName: "photo")
                    .font(.system(size: 12, weight: .semibold))
                Text("از گالری")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Color.grayText)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(Capsule().fill(Color.white))
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            pickerItem = nil
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    onImage(image)
                }
            }
        }
    }
}
