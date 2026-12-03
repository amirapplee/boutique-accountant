//
//  ComingSoonView.swift
//  بوتیک حسابدار
//

import SwiftUI

struct ComingSoonView: View {
    let title: String
    let icon: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Color.rose.opacity(0.45))
            Text(title)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("این بخش به‌زودی اضافه می‌شود")
                .font(.system(size: 13))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.creamBackground)
    }
}
