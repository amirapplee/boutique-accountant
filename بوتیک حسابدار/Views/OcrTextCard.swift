//
//  OcrTextCard.swift
//  بوتیک حسابدار
//

import SwiftUI

/// کارت متن خام خوانده‌شده روی گوشی — قابل ویرایش و تحلیل مجدد
struct OcrTextCard: View {
    @Binding var text: String
    var onRetry: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "text.viewfinder")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.orangeWarm)
                Text("متن خوانده‌شده روی گوشی (قابل ویرایش)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
            TextEditor(text: $text)
                .font(.system(size: 12))
                .frame(height: 140)
                .padding(6)
                .scrollContentBackground(.hidden)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.creamBackground)
                )
            Button {
                onRetry()
            } label: {
                Label("تحلیل مجدد متن با هوش مصنوعی", systemImage: "arrow.clockwise")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.rose)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.rose.opacity(0.12)))
            }
        }
        .cardStyle()
    }
}
