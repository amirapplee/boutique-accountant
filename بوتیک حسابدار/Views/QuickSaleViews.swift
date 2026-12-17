//
//  QuickSaleViews.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

// MARK: - کارت ثبت فروش سریع

struct QuickSaleCard: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Product.dateAdded, order: .reverse)
    private var products: [Product]

    @State private var searchText = ""
    @State private var selected: Product?
    @State private var quantity = 1
    @State private var showCustom = false
    @State private var customName = ""
    @State private var customAmountText = ""
    @State private var errorMessage: String?
    @State private var successMessage: String?

    @State private var showScan = false
    @State private var showCart = false

    private var searchResults: [Product] {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        return products.filter {
            $0.name.localizedCaseInsensitiveContains(q)
                || $0.category.localizedCaseInsensitiveContains(q)
                || (!$0.code.isEmpty && $0.code.contains(q))
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            header

            if showCustom {
                customPanel
                Button {
                    withAnimation(.spring(duration: 0.25)) {
                        showCustom = false
                        errorMessage = nil
                    }
                } label: {
                    Text("انتخاب از اجناس ثبت‌شده")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.rose)
                }
            } else {
                searchBar

                if !searchResults.isEmpty {
                    resultList
                } else if let p = selected {
                    selectedPanel(p)
                } else {
                    popularChips
                    customSaleButton
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.expenseRed)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let successMessage {
                Text(successMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.incomeGreen)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .cardStyle()
        .sheet(isPresented: $showScan) {
            ScanNotebookView()
        }
        .sheet(isPresented: $showCart) {
            CartView()
        }
    }

    // MARK: سربرگ

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("ثبت فروش")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Text("خروج تک‌تک اجناس")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }
            Spacer()
            Button {
                showCart = true
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.cardBlush)
                        .frame(width: 38, height: 38)
                    Image(systemName: "cart.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.roseDark)
                }
            }
            Button {
                showScan = true
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.incomeGreen.opacity(0.12))
                        .frame(width: 38, height: 38)
                    Image(systemName: "camera.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.incomeGreen)
                }
            }
            ZStack {
                Circle()
                    .fill(Color.rose.opacity(0.14))
                    .frame(width: 38, height: 38)
                Image(systemName: "bag.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.rose)
            }
        }
    }

    // MARK: جست‌وجو

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundStyle(Color.grayText)
            TextField("جست‌وجوی جنس...", text: $searchText)
                .font(.system(size: 14))
                .foregroundStyle(Color.textDark)
                .onChange(of: searchText) { _, _ in
                    selected = nil
                    quantity = 1
                    errorMessage = nil
                }
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.grayText.opacity(0.6))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.creamBackground))
    }

    // MARK: نتایج جست‌وجو

    private var resultList: some View {
        VStack(spacing: 0) {
            ForEach(Array(searchResults.prefix(5).enumerated()), id: \.element.productId) { index, p in
                Button {
                    select(p)
                } label: {
                    HStack {
                        ProductPhoto(product: p)
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.textDark)
                            Text("\(Fmt.money(p.sellPrice)) تومان")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.grayText)
                        }
                        Spacer()
                        Text("موجودی: \(Fmt.fa(String(p.stock)))")
                            .font(.system(size: 11))
                            .foregroundStyle(p.stock == 0 ? Color.expenseRed : Color.incomeGreen)
                    }
                    .padding(.vertical, 9)
                    .contentShape(Rectangle())
                }
                if index < min(searchResults.count, 5) - 1 {
                    Divider().opacity(0.5)
                }
            }
        }
    }

    // MARK: اجناس پرفروش (نمونه اول)

    private var popularChips: some View {
        Group {
            if !products.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(products.prefix(5)) { p in
                            Button {
                                select(p)
                            } label: {
                                HStack(spacing: 8) {
                                    ProductPhoto(product: p)
                                        .frame(width: 22, height: 22)
                                        .clipShape(Circle())
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(p.name)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Color.textDark)
                                            .lineLimit(1)
                                        Text("\(Fmt.money(p.sellPrice)) تومان")
                                            .font(.system(size: 10))
                                            .foregroundStyle(Color.grayText)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(Color.creamBackground))
                                .overlay(Capsule().stroke(Color.grayText.opacity(0.15), lineWidth: 1))
                            }
                        }
                    }
                }
            }
        }
    }

    private var customSaleButton: some View {
        Button {
            withAnimation(.spring(duration: 0.25)) {
                showCustom = true
                errorMessage = nil
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                Text("فروش جنس ثبت‌نشده")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Color.grayText)
        }
    }

    // MARK: پنل جنس انتخاب‌شده

    private func selectedPanel(_ p: Product) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.textDark)
                    Text("\(Fmt.money(p.sellPrice)) تومان برای هر واحد")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.grayText)
                }
                Spacer()
                Text("موجودی: \(Fmt.fa(String(p.stock)))")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(p.stock == 0 ? Color.expenseRed : Color.incomeGreen)
            }

            HStack(spacing: 20) {
                Button {
                    if quantity > 1 { quantity -= 1 }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.creamBackground))
                }
                Text(Fmt.fa(String(quantity)))
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Color.textDark)
                    .frame(minWidth: 50)
                Button {
                    if quantity < p.stock { quantity += 1 }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.creamBackground))
                }
            }

            VStack(spacing: 6) {
                HStack {
                    Text("مبلغ کل")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.grayText)
                    Spacer()
                    Text("\(Fmt.money(Double(quantity) * p.sellPrice)) تومان")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.textDark)
                }
                if p.unitProfit != 0 {
                    HStack {
                        Text("سود این فروش")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.grayText)
                        Spacer()
                        Text("\(Fmt.money(Double(quantity) * p.unitProfit)) تومان")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.incomeGreen)
                    }
                }
            }

            registerButton {
                registerProductSale(p)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.creamBackground))
    }

    // MARK: پنل جنس ثبت‌نشده

    private var customPanel: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("نام جنس")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.grayText)
                TextField("مثلاً: روسری نخی", text: $customName)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textDark)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.creamBackground))

            VStack(alignment: .leading, spacing: 8) {
                Text("مبلغ")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.grayText)
                HStack(spacing: 8) {
                    TextField("۰", text: $customAmountText)
                        .keyboardType(.numberPad)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .onChange(of: customAmountText) { _, newValue in
                            let n = Fmt.numericOnly(newValue)
                            customAmountText = n == 0 ? "" : Fmt.money(Double(n))
                        }
                    Text("تومان")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.grayText)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.creamBackground))

            registerButton {
                registerCustomSale()
            }
        }
    }

    private func registerButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("ثبت فروش")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.rose)
                        .shadow(color: Color.rose.opacity(0.35), radius: 8, y: 4)
                )
        }
    }

    // MARK: منطق

    private func select(_ p: Product) {
        withAnimation(.spring(duration: 0.25)) {
            selected = p
            quantity = 1
            searchText = ""
            errorMessage = nil
        }
    }

    private func registerProductSale(_ p: Product) {
        guard quantity <= p.stock else {
            errorMessage = "موجودی کافی نیست (موجودی فعلی: \(Fmt.fa(String(p.stock))))"
            return
        }
        p.stock -= quantity
        modelContext.insert(
            Transaction(
                kind: .sale,
                amount: Double(quantity) * p.sellPrice,
                title: "فروش \(p.name)",
                category: p.category,
                date: .now,
                quantity: quantity,
                productRef: p.productId
            )
        )
        flashSuccess("فروش \(p.name) ثبت شد")
        withAnimation(.spring(duration: 0.25)) {
            selected = nil
            quantity = 1
            searchText = ""
        }
    }

    private func registerCustomSale() {
        let amount = Double(Fmt.numericOnly(customAmountText))
        let name = customName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            errorMessage = "لطفاً نام جنس را وارد کنید"
            return
        }
        guard amount > 0 else {
            errorMessage = "لطفاً مبلغ را وارد کنید"
            return
        }
        modelContext.insert(
            Transaction(kind: .sale, amount: amount, title: "فروش \(name)", date: .now)
        )
        flashSuccess("فروش \(name) ثبت شد")
        customName = ""
        customAmountText = ""
    }

    private func flashSuccess(_ message: String) {
        errorMessage = nil
        successMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            successMessage = nil
        }
    }
}

// MARK: - فروش‌های امروز با امکان لغو

struct TodaySalesCard: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse)
    private var transactions: [Transaction]
    @Query
    private var products: [Product]

    private var todaySales: [Transaction] {
        transactions.filter { $0.kind == .sale && Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("فروش‌های امروز")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
                Text("\(Fmt.fa(String(todaySales.count))) فروش")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }
            .padding(.bottom, 4)

            if todaySales.isEmpty {
                Text("امروز هنوز فروشی ثبت نشده")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.grayText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            } else {
                ForEach(Array(todaySales.enumerated()), id: \.element.persistentModelID) { index, t in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.textDark)
                                .lineLimit(1)
                            Text("\(Fmt.money(t.amount)) تومان")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.incomeGreen)
                        }
                        Spacer()
                        Text(Fmt.time(t.date))
                            .font(.system(size: 11))
                            .foregroundStyle(Color.grayText)
                        Button {
                            undo(t)
                        } label: {
                            Text("لغو")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.expenseRed)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.expenseRed.opacity(0.1)))
                        }
                    }
                    .padding(.vertical, 6)
                    if index < todaySales.count - 1 {
                        Divider().opacity(0.5)
                    }
                }
            }
        }
        .cardStyle()
    }

    private func undo(_ t: Transaction) {
        if let ref = t.productRef,
           let p = products.first(where: { $0.productId == ref }) {
            p.stock += t.quantity
        }
        modelContext.delete(t)
    }
}
