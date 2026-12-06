//
//  ProductsView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct ProductsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Product.dateAdded, order: .reverse)
    private var products: [Product]

    @State private var searchText = ""
    @State private var filter: Filter = .all
    @State private var showAdd = false
    @State private var editing: Product?
    @State private var stockTarget: StockTarget?
    @State private var showInvoiceScan = false

    enum Filter: CaseIterable, Identifiable {
        case all, low, out
        var id: Self { self }

        var label: String {
            switch self {
            case .all: return "همه"
            case .low: return "کم موجود"
            case .out: return "اتمام"
            }
        }

        var icon: String {
            switch self {
            case .all: return "square.grid.2x2.fill"
            case .low: return "exclamationmark.triangle.fill"
            case .out: return "minus.circle"
            }
        }
    }

    struct StockTarget: Identifiable {
        let id = UUID()
        let product: Product
        let isStockIn: Bool
    }

    private var filtered: [Product] {
        products.filter { p in
            let q = searchText.trimmingCharacters(in: .whitespaces)
            let matchesSearch = q.isEmpty
                || p.name.localizedCaseInsensitiveContains(q)
                || p.category.localizedCaseInsensitiveContains(q)
                || (!p.code.isEmpty && p.code.contains(q))
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .low: matchesFilter = (p.stock >= 1 && p.stock <= 3)
            case .out: matchesFilter = (p.stock == 0)
            }
            return matchesSearch && matchesFilter
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        header
                        invoiceScanButton
                        searchBar
                        filterChips
                        if filtered.isEmpty {
                            emptyState
                        } else {
                            ForEach(filtered) { product in
                                ProductCard(
                                    product: product,
                                    onEdit: { editing = product },
                                    onDelete: { modelContext.delete(product) },
                                    onStockIn: { stockTarget = StockTarget(product: product, isStockIn: true) },
                                    onStockOut: { stockTarget = StockTarget(product: product, isStockIn: false) }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 130)
                }
            }
            .overlay(alignment: .bottom) { addButton }
            .sheet(isPresented: $showAdd) {
                AddEditProductView(product: nil)
            }
            .sheet(item: $editing) { p in
                AddEditProductView(product: p)
            }
            .sheet(item: $stockTarget) { target in
                StockAdjustView(product: target.product, isStockIn: target.isStockIn)
            }
            .sheet(isPresented: $showInvoiceScan) {
                ScanInvoiceView()
            }
        }
    }

    // MARK: - سربرگ

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("اجناس")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("\(Fmt.fa(String(products.count))) قلم کالا در انبار")
                .font(.system(size: 14))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - دکمه فاکتور ورودی

    private var invoiceScanButton: some View {
        Button {
            showInvoiceScan = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "doc.badge.plus")
                    .font(.system(size: 14, weight: .semibold))
                Text("ثبت فاکتور ورودی با دوربین")
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundStyle(Color.rose)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
            )
        }
    }

    // MARK: - جست‌وجو

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundStyle(Color.grayText)
            TextField("جستجو در نام، دسته یا کد کالا...", text: $searchText)
                .font(.system(size: 14))
                .foregroundStyle(Color.textDark)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
        .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
    }

    // MARK: - فیلترها

    private var filterChips: some View {
        HStack(spacing: 10) {
            ForEach(Filter.allCases) { f in
                Button {
                    withAnimation(.spring(duration: 0.25)) { filter = f }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: f.icon)
                            .font(.system(size: 11, weight: .semibold))
                        Text(f.label)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(filter == f ? Color.rose : Color.grayText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(filter == f ? Color.rose.opacity(0.14) : Color.white)
                    )
                    .shadow(color: Color(white: 0.7).opacity(0.12), radius: 6, y: 3)
                }
            }
        }
    }

    // MARK: - حالت خالی

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tshirt")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(Color.rose.opacity(0.4))
            Text("هنوز جنس ثبت نشده")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.grayText)
            Text("با دکمه + اولین جنس بوتیک را اضافه کنید")
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: - دکمه +

    private var addButton: some View {
        HStack {
            Button {
                showAdd = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 60)
                    .background(
                        Circle().fill(LinearGradient(colors: [Color.rose, Color.roseDark],
                                                     startPoint: .top, endPoint: .bottom))
                    )
                    .shadow(color: Color.rose.opacity(0.45), radius: 14, y: 7)
            }
            Spacer()
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 96)
    }
}

// MARK: - کارت محصول

private struct ProductCard: View {
    let product: Product
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onStockIn: () -> Void
    let onStockOut: () -> Void

    private var stockColor: Color {
        switch product.stockState {
        case .ok: return Color.incomeGreen
        case .low: return Color.orangeWarm
        case .out: return Color.expenseRed
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                // تصویر جنس: عکس در صورت وجود، وگرنه آیکون رنگی
                ProductPhoto(product: product)
                    .frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(product.name)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .lineLimit(1)
                    if !product.subtitle.isEmpty {
                        Text(product.subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.grayText)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Menu {
                    Button(action: onEdit) {
                        Label("ویرایش", systemImage: "pencil")
                    }
                    Button(role: .destructive, action: onDelete) {
                        Label("حذف", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.grayText.opacity(0.08)))
                }
            }

            HStack(spacing: 0) {
                statView("موجودی", value: Fmt.fa(String(product.stock)), unit: nil, valueColor: stockColor)
                Divider().frame(height: 40).opacity(0.3)
                statView("قیمت فروش", value: Fmt.money(product.sellPrice), unit: "تومان", valueColor: Color.textDark)
                Divider().frame(height: 40).opacity(0.3)
                statView("سود هر واحد", value: Fmt.money(product.unitProfit), unit: "تومان", valueColor: Color.incomeGreen)
            }

            HStack(spacing: 10) {
                stockButton(title: "ورود موجودی", icon: "arrow.up", isStockIn: true)
                stockButton(title: "خروج موجودی", icon: "arrow.down", isStockIn: false)
            }
        }
        .cardStyle()
        .contentShape(Rectangle())
        .onTapGesture { onEdit() }
    }

    private func statView(_ label: String, value: String, unit: String?, valueColor: Color) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Color.grayText)
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let unit {
                Text(unit)
                    .font(.system(size: 10))
                    .foregroundStyle(Color.grayText.opacity(0.7))
            } else {
                Text(" ")
                    .font(.system(size: 10))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func stockButton(title: String, icon: String, isStockIn: Bool) -> some View {
        Button {
            if isStockIn { onStockIn() } else { onStockOut() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(isStockIn ? Color.incomeGreen : Color.rose)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isStockIn ? Color.incomeGreen.opacity(0.1) : Color.rose.opacity(0.1))
            )
        }
    }
}
