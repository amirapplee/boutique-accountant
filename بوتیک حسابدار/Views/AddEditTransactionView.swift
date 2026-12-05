//
//  AddEditTransactionView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct AddEditTransactionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let editing: Transaction?

    @State private var kind: TransactionKind = .sale
    @State private var title = ""
    @State private var amountText = ""
    @State private var category = ""
    @State private var date = Date.now
    @State private var note = ""
    @State private var errorMessage: String?

    private var amountValue: Double {
        Double(Fmt.numericOnly(amountText)) ?? 0
    }

    private var categories: [String] {
        switch kind {
        case .sale: return ["بلوز بافت", "بلوز نخی", "تونیک بافت", "تونیک نخی", "مانتو بافت", "مانتو نخی", "شلوار و دامن نخی", "دامن شلوار بافت", "ژاکت", "تاپ و تی‌شرت", "پیراهن ساحلی", "بلوز و تونیک مجلسی", "دامن مجلسی"]
        case .purchase: return ["پارچه", "دوخت و تولید", "لوازم و اکسسوری", "سایر"]
        case .expense: return ["اجاره", "قبض‌ها", "حقوق", "تبلیغات", "پارچه و لوازم", "متفرقه"]
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        kindPicker
                        fieldCard("عنوان") {
                            TextField("مثلاً: فروش مانتو", text: $title)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
                        }
                        fieldCard("مبلغ") {
                            HStack(spacing: 8) {
                                TextField("۰", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(Color.textDark)
                                    .onChange(of: amountText) { _, newValue in
                                        formatAmount(newValue)
                                    }
                                Text("تومان")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.grayText)
                            }
                        }
                        fieldCard("دسته‌بندی") {
                            Picker("", selection: $category) {
                                ForEach(categories, id: \.self) { Text($0).tag($0) }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .tint(Color.textDark)
                        }
                        fieldCard("تاریخ") {
                            DatePicker("", selection: $date, displayedComponents: [.date])
                                .labelsHidden()
                                .tint(Color.rose)
                                .environment(\.calendar, Fmt.persianCalendar)
                                .environment(\.locale, Fmt.faLocale)
                        }
                        fieldCard("یادداشت (اختیاری)") {
                            TextField("اختیاری", text: $note, axis: .vertical)
                                .font(.system(size: 14))
                                .foregroundStyle(Color.textDark)
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.expenseRed)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        saveButton

                        if let editing {
                            Button(role: .destructive) {
                                modelContext.delete(editing)
                                dismiss()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "trash")
                                    Text("حذف تراکنش")
                                }
                                .font(.system(size: 14, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color.expenseRed.opacity(0.1))
                                )
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle(editing == nil ? "تراکنش جدید" : "ویرایش تراکنش")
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

    private var kindPicker: some View {
        HStack(spacing: 4) {
            ForEach(TransactionKind.allCases) { k in
                Button {
                    withAnimation(.spring(duration: 0.25)) {
                        kind = k
                        if !categories.contains(category) {
                            category = categories.first ?? ""
                        }
                    }
                } label: {
                    Text(k.label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(kind == k ? .white : Color.grayText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(kind == k ? Color.rose : Color.clear)
                        )
                }
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
        .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
    }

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

    private var saveButton: some View {
        Button {
            save()
        } label: {
            Text(editing == nil ? "ثبت تراکنش" : "ذخیره تغییرات")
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

    // MARK: - منطق

    private func formatAmount(_ newValue: String) {
        let n = Fmt.numericOnly(newValue)
        amountText = n == 0 ? "" : Fmt.money(Double(n))
    }

    private func populate() {
        guard let t = editing else {
            category = categories.first ?? ""
            return
        }
        kind = t.kind
        title = t.title
        amountText = Fmt.money(t.amount)
        category = categories.contains(t.category) ? t.category : (categories.first ?? "")
        date = t.date
        note = t.note
    }

    private func save() {
        let amount = Double(Fmt.numericOnly(amountText))
        guard amount > 0 else {
            errorMessage = "لطفاً مبلغ را وارد کنید"
            return
        }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            errorMessage = "لطفاً عنوان را وارد کنید"
            return
        }

        if let t = editing {
            t.kindRaw = kind.rawValue
            t.amount = amount
            t.title = trimmedTitle
            t.category = category
            t.date = date
            t.note = note
        } else {
            modelContext.insert(
                Transaction(kind: kind, amount: amount, title: trimmedTitle,
                            category: category, date: date, note: note)
            )
        }
        dismiss()
    }
}
