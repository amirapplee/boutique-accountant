//
//  ScanStepLog.swift
//  بوتیک حسابدار
//

import SwiftUI

struct ScanStepLogEntry: Identifiable {
    let id = UUID()
    let title: String
    let ok: Bool
    let detail: String?
}

/// گزارش گام‌به‌گام اجرای اسکن با دلیل دقیق شکست هر مرحله
struct ScanStepLogCard: View {
    let entries: [ScanStepLogEntry]

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "list.bullet.rectangle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.orangeWarm)
                Text("مراحل انجام کار")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
            ForEach(entries) { entry in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: entry.ok ? "checkmark" : "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(entry.ok ? Color.incomeGreen : Color.expenseRed))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(entry.ok ? Color.textDark : Color.expenseRed)
                        if let detail = entry.detail, !detail.isEmpty {
                            Text(detail)
                                .font(.system(size: 10))
                                .foregroundStyle(Color.grayText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.15), radius: 6, y: 3)
        )
    }
}
