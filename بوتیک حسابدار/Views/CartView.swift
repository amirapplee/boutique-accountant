//
//  CartView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct CartEntry: Equatable {
    let productId: UUID
    var qty: Int
}

/// سبد فروش بین باز کردن‌های صفحه در حافظه می‌ماند
enum CartStore {
    static var entries: [CartEntry] = []
    static func clear() { entries = [] }
}

struct CartView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query
    private var products: [Product]

    @State private var entries: [CartEntry] = CartStore.entries
    @State private var searchText = ""
    @State private var errorMessage: String?
    @State private var successMessage: String?

    private var searchResults: [Product] {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        return products.filter {
            $0.name.localizedCaseInsensitiveContains(q)
                || $0.category.localizedCaseInsensitiveContains(q)
                || (!$0.code.isEmpty && $0.code.contains(q))
        }
    }

    private var cartRows: [(product: Product, qty: Int)] {
        entries.compactMap { entry in
            guard let p = products.first(where: { $0.productId == entry.productId }) else {
                return nil
            }
            return (p, entry.qty)
        }
    }

    private var totalQty: Int {
        cartRows.reduce(0) { $0 + $1.qty }
    }

    private var totalAmount: Double {
        cartRows.reduce(0.0) { $0 + Double($1.qty) * $1.product.sellPrice }
    }

    private var totalProfit: Double {
        cartRows.reduce(0.0) { $0 + Double($1.qty) * ($1.product.sellPrice - $1.product.buyPrice) }
    }

    var body: some View {
        ZStack {
            Color.creamBackground.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    topBar
                    searchBar

                    if !searchText.isEmpty && !searchResults.isEmpty {
                        searchResultsCard
                    }

                    cartCard

                    if !cartRows.isEmpty {
                        totalsCard
                        registerButton
                    }

                    if let successMessage {
                        Text(successMessage)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.incomeGreen)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
        }
    }

    // MARK: - سربرگ

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    CartStore.entries = entries
                    dismiss()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.rose)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Color.rose.opacity(0.12)))
                }
                Spacer()
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("سبد فروش")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Text(Fmt.fullPersianDate(.now))
                    .font(.system(size: 13))
                    .foregroundStyle(Color.grayText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - جست‌وجو

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundStyle(Color.grayText)
            TextField("جستجو در جنس، دسته یا کالا...", text: $searchText)
                .font(.system(size: 14))
                .foregroundStyle(Color.textDark)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
        .shadow(color: Color(white: 0.7).opacity(0.15), radius: 6, y: 3)
    }

    private var searchResultsCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(searchResults.prefix(6).enumerated()), id: \.element.productId) { index, p in
                Button {
                    addToCart(p)
                } label: {
                    HStack(spacing: 10) {
                        ProductPhoto(product: p)
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.name)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(Color.textDark)
                            Text("\(Fmt.money(p.sellPrice)) تومان")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.grayText)
                        }
                        Spacer()
                        Text(p.stock == 0 ? "ناموجود" : "افزودن +")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(p.stock == 0 ? Color.expenseRed : Color.rose)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .disabled(p.stock == 0)
                if index < min(searchResults.count, 6) - 1 {
                    Divider().opacity(0.5)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.15), radius: 6, y: 3)
        )
    }

    // MARK: - اقلام سبد

    private var cartCard: some View {
        VStack(spacing: 2) {
            if cartRows.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "cart")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.rose.opacity(0.4))
                    Text("سبد خالی است")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                    Text("با جست‌وجوی بالا جنس به سبد اضافه کنید")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.grayText.opacity(0.7))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 26)
            } else {
                ForEach(Array(cartRows.enumerated()), id: \.element.product.productId) { index, row in
                    cartRow(row.product, qty: row.qty, index: index)
                    if index < cartRows.count - 1 {
                        Divider().opacity(0.5)
                    }
                }
            }
        }
        .cardStyle()
    }

    private func cartRow(_ p: Product, qty: Int, index: Int) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ProductPhoto(product: p)
                    .frame(width: 74, height: 74)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(p.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .lineLimit(1)
                    if !p.code.isEmpty {
                        Text("کد \(Fmt.fa(p.code))")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.grayText)
                    }
                    Text("\(Fmt.money(p.sellPrice)) تومان")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.textDark)
                }

                Spacer()

                Button {
                    removeFromCart(index: index)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.rose)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Color.rose.opacity(0.1)))
                }
            }

            HStack {
                Spacer()
                HStack(spacing: 16) {
                    Button {
                        changeQty(index: index, delta: -1)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.rose)
                    }
                    Text(Fmt.fa(String(qty)))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .frame(minWidth: 30)
                    Button {
                        changeQty(index: index, delta: 1)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.rose)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.rose.opacity(0.1)))
            }
        }
        .padding(.vertical, 10)
    }

    // MARK: - جمع کل

    private var totalsCard: some View {
        VStack(spacing: 12) {
            HStack {
                Text("جمع کل")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
            HStack(spacing: 0) {
                statCol("تعداد جنس", "\(Fmt.fa(String(totalQty))) جنس", color: .textDark)
                Divider().frame(height: 42).opacity(0.3)
                statCol("مبلغ کل", "\(Fmt.money(totalAmount)) تومان", color: .textDark)
                Divider().frame(height: 42).opacity(0.3)
                statCol("سود فروش", "\(Fmt.money(totalProfit)) تومان", color: .incomeGreen)
            }
        }
        .cardStyle()
    }

    private func statCol(_ label: String, _ value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(Color.grayText)
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var registerButton: some View {
        Button {
            registerCart()
        } label: {
            Text("ثبت سبد (\(Fmt.fa(String(totalQty))) جنس)")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(Color.rose)
                        .shadow(color: Color.rose.opacity(0.45), radius: 12, y: 6)
                )
        }
        .disabled(cartRows.isEmpty)
        .opacity(cartRows.isEmpty ? 0.5 : 1)
    }

    // MARK: - منطق

    private func addToCart(_ p: Product) {
        if let idx = entries.firstIndex(where: { $0.productId == p.productId }) {
            if entries[idx].qty < p.stock {
                entries[idx].qty += 1
            } else {
                errorMessage = nil
                showToast("به بیشینه موجودی رسیده است", isError: true)
                return
            }
        } else {
            guard p.stock > 0 else {
                showToast("این جنس موجودی ندارد", isError: true)
                return
            }
            entries.append(CartEntry(productId: p.productId, qty: min(1, p.stock)))
        }
        CartStore.entries = entries
    }

    private func changeQty(index: Int, delta: Int) {
        guard let p = products.first(where: { $0.productId == entries[index].productId }) else { return }
        let newQty = entries[index].qty + delta
        if delta > 0 && newQty > p.stock {
            showToast("موجودی \(p.name) فقط \(Fmt.fa(String(p.stock))) عدد است", isError: true)
            return
        }
        if newQty < 1 { return }
        entries[index].qty = newQty
        CartStore.entries = entries
    }

    private func removeFromCart(index: Int) {
        entries.remove(at: index)
        CartStore.entries = entries
    }

    private func registerCart() {
        for row in cartRows {
            guard row.qty <= row.product.stock else {
                errorMessage = "موجودی \(row.product.name) کافی نیست"
                showToast("موجودی \(row.product.name) کافی نیست", isError: true)
                return
            }
        }
        for row in cartRows {
            row.product.stock -= row.qty
            modelContext.insert(
                Transaction(kind: .sale,
                            amount: Double(row.qty) * row.product.sellPrice,
                            title: "فروش \(row.product.name)",
                            category: row.product.category,
                            date: .now,
                            quantity: row.qty,
                            productRef: row.product.productId)
            )
        }
        CartStore.clear()
        entries = []
        errorMessage = nil
        successMessage = "سبد با موفقیت ثبت شد"
        Task {
            try? await Task.sleep(nanoseconds: 900_000_000)
            dismiss()
        }
    }

    private func showToast(_ text: String, isError: Bool) {
        errorMessage = isError ? text : nil
    }
}
