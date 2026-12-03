//
//  ChecksView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct ChecksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Check.dueDate)
    private var checks: [Check]
    @Query
    private var transactions: [Transaction]

    @State private var filter: Filter = .all
    @State private var showAdd = false
    @State private var editing: Check?

    enum Filter: CaseIterable, Identifiable {
        case all, dueSoon, paid
        var id: Self { self }

        var label: String {
            switch self {
            case .all: return "همه"
            case .dueSoon: return "نزدیک سررسید"
            case .paid: return "پاس‌شده"
            }
        }
    }

    private var pendingChecks: [Check] { checks.filter { !$0.isPaid } }
    private var totalPending: Double { pendingChecks.reduce(0.0) { $0 + $1.amount } }

    private var filtered: [Check] {
        checks.filter {
            switch filter {
            case .all: return true
            case .dueSoon: return $0.isDueSoon
            case .paid: return $0.isPaid
            }
        }
    }

    var body: some View {
        ZStack {
            Color.creamBackground.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    header
                    summaryCard
                    filterChips
                    if filtered.isEmpty {
                        emptyState
                    } else {
                        ForEach(filtered) { check in
                            CheckCard(
                                check: check,
                                onMarkPaid: { markPaid(check) },
                                onUnmark: { unmarkPaid(check) },
                                onEdit: { editing = check },
                                onDelete: { deleteCheck(check) }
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
            AddEditCheckView(check: nil)
        }
        .sheet(item: $editing) { c in
            AddEditCheckView(check: c)
        }
        .task {
            await CheckReminder.rescheduleAll(checks: checks)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("چک‌ها")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("چک‌های پرداختی به فروشنده‌ها")
                .font(.system(size: 14))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var summaryCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.rose.opacity(0.14))
                    .frame(width: 42, height: 42)
                Image(systemName: "doc.text.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.rose)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("مجموع چک‌های در جریان")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.grayText)
                Text("\(Fmt.money(totalPending)) تومان")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.textDark)
            }
            Spacer()
            Text("\(Fmt.fa(String(pendingChecks.count))) چک")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.rose)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.rose.opacity(0.12)))
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
        )
    }

    private var filterChips: some View {
        HStack(spacing: 10) {
            ForEach(Filter.allCases) { f in
                Button {
                    withAnimation(.spring(duration: 0.25)) { filter = f }
                } label: {
                    Text(f.label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(filter == f ? Color.rose : Color.grayText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(filter == f ? Color.rose.opacity(0.14) : Color.white)
                        )
                        .shadow(color: Color(white: 0.7).opacity(0.12), radius: 6, y: 3)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.text")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(Color.rose.opacity(0.4))
            Text("چکی ثبت نشده")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.grayText)
            Text("با دکمه + چک‌های پرداختی را ثبت کنید تا یادآوری بگیرید")
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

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

    // MARK: - منطق

    private func markPaid(_ check: Check) {
        check.isPaid = true
        check.paidAt = .now
        modelContext.insert(
            Transaction(kind: .expense,
                        amount: check.amount,
                        title: "چک به \(check.payee)",
                        category: "چک",
                        date: .now,
                        checkRef: check.checkId)
        )
        Task { await CheckReminder.rescheduleAll(checks: checks) }
    }

    private func unmarkPaid(_ check: Check) {
        check.isPaid = false
        check.paidAt = nil
        for tx in transactions where tx.checkRef == check.checkId {
            modelContext.delete(tx)
        }
        Task { await CheckReminder.rescheduleAll(checks: checks) }
    }

    private func deleteCheck(_ check: Check) {
        for tx in transactions where tx.checkRef == check.checkId {
            modelContext.delete(tx)
        }
        modelContext.delete(check)
        Task { await CheckReminder.rescheduleAll(checks: checks) }
    }
}

// MARK: - کارت چک

private struct CheckCard: View {
    let check: Check
    let onMarkPaid: () -> Void
    let onUnmark: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    private var daysText: String {
        guard let days = check.daysRemaining else { return "" }
        if check.isPaid { return "پاس شد" }
        if days == 0 { return "سررسید امروز" }
        if days == 1 { return "۱ روز مانده" }
        if days > 1 { return "\(Fmt.fa(String(days))) روز مانده" }
        return "\(Fmt.fa(String(-days))) روز گذشته"
    }

    private var daysColor: Color {
        if check.isPaid { return Color.incomeGreen }
        guard let days = check.daysRemaining else { return Color.grayText }
        if days < 0 { return Color.expenseRed }
        if days <= 7 { return Color.orangeWarm }
        return Color.grayText
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(check.isPaid ? Color.incomeGreen.opacity(0.14)
                              : (check.isDueSoon ? Color.orangeWarm.opacity(0.14) : Color.grayText.opacity(0.08)))
                        .frame(width: 40, height: 40)
                    Image(systemName: check.isPaid ? "checkmark" : (check.isDueSoon ? "clock.fill" : "doc.text"))
                        .font(.system(size: 15))
                        .foregroundStyle(check.isPaid ? Color.incomeGreen
                                         : (check.isDueSoon ? Color.orangeWarm : Color.grayText))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Fmt.money(check.amount)) تومانی به \(check.payee)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.textDark)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text("سررسید \(Fmt.persianDate(check.dueDate))")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.grayText)
                        Text(daysText)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(daysColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(daysColor.opacity(0.12)))
                    }
                    if !check.bank.isEmpty || !check.checkNumber.isEmpty {
                        Text("\(check.bank.isEmpty ? "—" : check.bank) • چک \(check.checkNumber.isEmpty ? "—" : Fmt.fa(check.checkNumber))")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.grayText)
                    }
                }

                Spacer()

                Menu {
                    if check.isPaid {
                        Button(action: onUnmark) { Label("لغو پاس", systemImage: "arrow.uturn.backward") }
                    } else {
                        Button(action: onMarkPaid) { Label("پاس شد", systemImage: "checkmark") }
                    }
                    Button(action: onEdit) { Label("ویرایش", systemImage: "pencil") }
                    Button(role: .destructive, action: onDelete) { Label("حذف", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.grayText.opacity(0.08)))
                }
            }

            if !check.isPaid {
                Button(action: onMarkPaid) {
                    Text("پاس شد")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.incomeGreen)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.incomeGreen.opacity(0.1))
                        )
                }
            }
        }
        .cardStyle()
        .contentShape(Rectangle())
        .onTapGesture { onEdit() }
    }
}

// MARK: - فرم ثبت/ویرایش چک

struct AddEditCheckView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let check: Check?

    @State private var amountText = ""
    @State private var payee = ""
    @State private var bank = ""
    @State private var checkNumber = ""
    @State private var dueDate = Date.now
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        fieldCard("مبلغ چک") {
                            HStack(spacing: 8) {
                                TextField("۰", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(Color.textDark)
                                    .onChange(of: amountText) { _, newValue in
                                        let n = Fmt.numericOnly(newValue)
                                        amountText = n == 0 ? "" : Fmt.money(Double(n))
                                    }
                                Text("تومان")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.grayText)
                            }
                        }
                        fieldCard("گیرنده") {
                            TextField("مثلاً: پارچه‌فروشی زهرا", text: $payee)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
                        }
                        HStack(spacing: 12) {
                            fieldCard("بانک") {
                                TextField("مثلاً: بانک ملت", text: $bank)
                                    .font(.system(size: 15))
                                    .foregroundStyle(Color.textDark)
                            }
                            fieldCard("شماره چک") {
                                TextField("اختیاری", text: $checkNumber)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 15))
                                    .foregroundStyle(Color.textDark)
                            }
                        }
                        fieldCard("تاریخ سررسید") {
                            DatePicker("", selection: $dueDate, displayedComponents: [.date])
                                .labelsHidden()
                                .tint(Color.rose)
                                .environment(\.calendar, Fmt.persianCalendar)
                                .environment(\.locale, Fmt.faLocale)
                        }
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.expenseRed)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Button {
                            save()
                        } label: {
                            Text(check == nil ? "ثبت چک" : "ذخیره تغییرات")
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
                    .padding(20)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle(check == nil ? "چک جدید" : "ویرایش چک")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("انصراف") { dismiss() }
                }
            }
            .onAppear { populate() }
        }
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

    private func populate() {
        guard let c = check else { return }
        amountText = Fmt.money(c.amount)
        payee = c.payee
        bank = c.bank
        checkNumber = c.checkNumber
        dueDate = c.dueDate
    }

    private func save() {
        let amount = Double(Fmt.numericOnly(amountText))
        let trimmedPayee = payee.trimmingCharacters(in: .whitespacesAndNewlines)
        guard amount > 0 else {
            errorMessage = "لطفاً مبلغ چک را وارد کنید"
            return
        }
        guard !trimmedPayee.isEmpty else {
            errorMessage = "لطفاً گیرنده چک را وارد کنید"
            return
        }
        if let c = check {
            c.amount = amount
            c.payee = trimmedPayee
            c.bank = bank.trimmingCharacters(in: .whitespaces)
            c.checkNumber = checkNumber.trimmingCharacters(in: .whitespaces)
            c.dueDate = dueDate
        } else {
            modelContext.insert(
                Check(payee: trimmedPayee,
                      amount: amount,
                      bank: bank.trimmingCharacters(in: .whitespaces),
                      checkNumber: checkNumber.trimmingCharacters(in: .whitespaces),
                      dueDate: dueDate)
            )
        }
        dismiss()
    }
}
