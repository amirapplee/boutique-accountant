//
//  AddEditProductView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData
import PhotosUI

struct AddEditProductView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let product: Product?

    @State private var name = ""
    @State private var category = ""
    @State private var code = ""
    @State private var buyPriceText = ""
    @State private var sellPriceText = ""
    @State private var stockText = ""
    @State private var errorMessage: String?
    @State private var photoData: Data?
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?

    private var buyPrice: Double { Double(Fmt.numericOnly(buyPriceText)) }
    private var sellPrice: Double { Double(Fmt.numericOnly(sellPriceText)) }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        photoCard
                        fieldCard("نام جنس") {
                            TextField("مثلاً: مانتو جلوباز مشکی", text: $name)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
                        }
                        HStack(spacing: 12) {
                            fieldCard("دسته") {
                                TextField("مثلاً: باباس رویی", text: $category)
                                    .font(.system(size: 15))
                                    .foregroundStyle(Color.textDark)
                            }
                            fieldCard("کد کالا") {
                                TextField("مثلاً: ۱۰۳۲", text: $code)
                                    .font(.system(size: 15))
                                    .foregroundStyle(Color.textDark)
                            }
                        }
                        fieldCard("قیمت خرید (هر واحد)") {
                            priceField($buyPriceText)
                        }
                        fieldCard("قیمت فروش (هر واحد)") {
                            priceField($sellPriceText)
                        }
                        fieldCard("تعداد موجودی فعلی") {
                            HStack(spacing: 8) {
                                TextField("۰", text: $stockText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(Color.textDark)
                                    .onChange(of: stockText) { _, newValue in
                                        let n = Fmt.numericOnly(newValue)
                                        stockText = n == 0 ? "" : Fmt.fa(String(n))
                                    }
                                Text("عدد")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.grayText)
                            }
                        }
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.expenseRed)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        saveButton
                    }
                    .padding(20)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle(product == nil ? "جنس جدید" : "ویرایش جنس")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("انصراف") { dismiss() }
                }
            }
            .onAppear { populate() }
        }
    }

    // MARK: - اجزا

    private func fieldCard<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.grayText)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
        )
    }

    private func priceField(_ text: Binding<String>) -> some View {
        HStack(spacing: 8) {
            TextField("۰", text: text)
                .keyboardType(.numberPad)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.textDark)
                .onChange(of: text.wrappedValue) { _, newValue in
                    let n = Fmt.numericOnly(newValue)
                    text.wrappedValue = n == 0 ? "" : Fmt.money(Double(n))
                }
            Text("تومان")
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText)
        }
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            Text(product == nil ? "ثبت جنس" : "ذخیره تغییرات")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.rose)
                        .shadow(color: Color.rose.opacity(0.35), radius: 10, y: 5)
                )
        }
    }

    // MARK: - عکس جنس

    private var photoCard: some View {
        fieldCard("عکس جنس (اختیاری)") {
            VStack(spacing: 10) {
                if let data = photoData, let image = ImageStore.image(from: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 140)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    HStack(spacing: 10) {
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label("گالری", systemImage: "photo")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.grayText)
                        }
                        Button {
                            showCamera = true
                        } label: {
                            Label("دوربین", systemImage: "camera")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.grayText)
                        }
                        Button(role: .destructive) {
                            photoData = nil
                        } label: {
                            Label("حذف عکس", systemImage: "trash")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.expenseRed)
                        }
                    }
                } else {
                    HStack(spacing: 10) {
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label("انتخاب از گالری", systemImage: "photo")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.rose)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Capsule().fill(Color.rose.opacity(0.12)))
                        }
                        Button {
                            showCamera = true
                        } label: {
                            Label("عکس با دوربین", systemImage: "camera")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.grayText)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Capsule().fill(Color.grayText.opacity(0.1)))
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker { image in
                photoData = ImageStore.jpegData(from: image)
            }
        }
        .onChange(of: pickerItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    photoData = ImageStore.jpegData(from: image)
                }
            }
        }
    }

    // MARK: - منطق

    private func populate() {
        guard let p = product else { return }
        name = p.name
        category = p.category
        code = p.code
        buyPriceText = Fmt.money(p.buyPrice)
        sellPriceText = Fmt.money(p.sellPrice)
        stockText = p.stock == 0 ? "" : Fmt.fa(String(p.stock))
        photoData = p.photoData
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "لطفاً نام جنس را وارد کنید"
            return
        }
        guard sellPrice > 0 else {
            errorMessage = "لطفاً قیمت فروش را وارد کنید"
            return
        }
        let stock = Fmt.numericOnly(stockText)

        if let p = product {
            p.name = trimmedName
            p.category = category.trimmingCharacters(in: .whitespaces)
            p.code = code.trimmingCharacters(in: .whitespaces)
            p.buyPrice = buyPrice
            p.sellPrice = sellPrice
            p.stock = stock
            p.photoData = photoData
        } else {
            modelContext.insert(
                Product(name: trimmedName,
                        category: category.trimmingCharacters(in: .whitespaces),
                        code: code.trimmingCharacters(in: .whitespaces),
                        buyPrice: buyPrice,
                        sellPrice: sellPrice,
                        stock: stock,
                        photoData: photoData)
            )
        }
        dismiss()
    }
}

// MARK: - ورود/خروج موجودی

struct StockAdjustView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let product: Product
    let isStockIn: Bool

    @State private var quantity = 1
    @State private var errorMessage: String?

    private var total: Double {
        Double(quantity) * (isStockIn ? product.buyPrice : product.sellPrice)
    }

    private var profit: Double {
        Double(quantity) * product.unitProfit
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 8) {
                Image(systemName: isStockIn ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(isStockIn ? Color.incomeGreen : Color.rose)
                Text(isStockIn ? "ورود موجودی" : "خروج موجودی")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.textDark)
            }
            .padding(.top, 20)

            Text(product.name)
                .font(.system(size: 13))
                .foregroundStyle(Color.grayText)

            HStack(spacing: 22) {
                Button {
                    if quantity > 1 { quantity -= 1 }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.grayText.opacity(0.1)))
                }
                Text(Fmt.fa(String(quantity)))
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color.textDark)
                    .frame(minWidth: 60)
                Button {
                    if isStockIn || quantity < product.stock {
                        quantity += 1
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.textDark)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.grayText.opacity(0.1)))
                }
            }

            VStack(spacing: 8) {
                HStack {
                    Text(isStockIn ? "مبلغ خرید" : "مبلغ فروش")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.grayText)
                    Spacer()
                    Text("\(Fmt.money(total)) تومان")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.textDark)
                }
                if !isStockIn && product.unitProfit != 0 {
                    HStack {
                        Text("سود این فروش")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.grayText)
                        Spacer()
                        Text("\(Fmt.money(profit)) تومان")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.incomeGreen)
                    }
                }
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.expenseRed)
            }

            Button {
                confirm()
            } label: {
                Text("ثبت")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.rose)
                            .shadow(color: Color.rose.opacity(0.35), radius: 10, y: 5)
                    )
            }
            Spacer(minLength: 10)
        }
        .padding(.horizontal, 20)
        .background(Color.creamBackground)
        .presentationDetents([.medium])
    }

    private func confirm() {
        if !isStockIn && quantity > product.stock {
            errorMessage = "موجودی کافی نیست (موجودی فعلی: \(Fmt.fa(String(product.stock))))"
            return
        }
        product.stock += isStockIn ? quantity : -quantity
        modelContext.insert(
            Transaction(
                kind: isStockIn ? .purchase : .sale,
                amount: total,
                title: isStockIn ? "خرید \(product.name)" : "فروش \(product.name)",
                category: product.category,
                date: .now
            )
        )
        dismiss()
    }
}
