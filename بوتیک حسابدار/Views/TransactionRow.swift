//
//  TransactionRow.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct TransactionRow: View {
    let transaction: Transaction
    @Query
    private var products: [Product]

    private var linkedProduct: Product? {
        guard let ref = transaction.productRef else { return nil }
        return products.first { $0.productId == ref }
    }

    private var kindColor: Color {
        transaction.kind == .sale ? Color.incomeGreen : Color.expenseRed
    }

    private var kindTint: Color {
        switch transaction.kind {
        case .sale: return Color.incomeGreen.opacity(0.12)
        case .purchase: return Color.orangeWarm.opacity(0.14)
        case .expense: return Color.cardBlush
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            // نشان دایره‌ای بالا/پایین (سمت راست)
            Image(systemName: transaction.kind == .sale ? "arrow.up" : "arrow.down")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(kindColor))
                .shadow(color: kindColor.opacity(0.35), radius: 5, y: 2)

            if let linkedProduct,
               ImageStore.image(from: linkedProduct.photoData) != nil {
                ProductPhoto(product: linkedProduct)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(kindTint)
                        .frame(width: 44, height: 44)
                    Image(systemName: transaction.kind.iconName)
                        .font(.system(size: 17))
                        .foregroundStyle(transaction.kind == .sale ? Color.incomeGreen : (transaction.kind == .purchase ? Color.orangeWarm : Color.roseDark))
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.title.isEmpty ? transaction.kind.label : transaction.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.textDark)
                    .lineLimit(1)
                Text("\(Fmt.money(transaction.amount)) تومان")
                    .font(.system(size: 13))
                    .foregroundStyle(kindColor)
            }

            Spacer(minLength: 8)

            Text("\(Fmt.dayLabel(transaction.date)) • \(Fmt.time(transaction.date))")
                .font(.system(size: 11))
                .foregroundStyle(Color.grayText)
                .lineLimit(1)
        }
        .padding(.vertical, 7)
    }
}
