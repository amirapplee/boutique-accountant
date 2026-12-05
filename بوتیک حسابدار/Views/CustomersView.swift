//
//  CustomersView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct CustomersView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Customer.dateAdded, order: .reverse)
    private var customers: [Customer]

    @State private var searchText = ""
    @State private var showAdd = false
    @State private var editing: Customer?

    private var filtered: [Customer] {
        customers.filter {
            searchText.isEmpty
                || $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.phone.contains(searchText)
        }
    }

    private var totalDebt: Double {
        customers.reduce(0.0) { $0 + $1.totalDebt }
    }

    private var overdueCustomers: [Customer] {
        DebtReminder.overdueCustomers(customers)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        header
                        totalDebtStrip
                        overdueCard
                        searchBar
                        if filtered.isEmpty {
                            emptyState
                        } else {
                            ForEach(filtered) { customer in
                                NavigationLink {
                                    CustomerDetailView(customer: customer)
                                } label: {
                                    CustomerRow(customer: customer,
                                                onEdit: { editing = customer },
                                                onDelete: { modelContext.delete(customer) })
                                }
                                .buttonStyle(.plain)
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
                AddEditCustomerView(customer: nil)
            }
            .sheet(item: $editing) { c in
                AddEditCustomerView(customer: c)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("مشتری‌ها")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("\(Fmt.fa(String(customers.count))) مشتری در دفتر")
                .font(.system(size: 14))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var totalDebtStrip: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.rose.opacity(0.14))
                    .frame(width: 36, height: 36)
                Image(systemName: "person.2.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.rose)
            }
            Text("مجموع بدهی کل")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.textDark)
            Spacer()
            Text("\(Fmt.money(totalDebt)) تومان")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(totalDebt > 0 ? Color.expenseRed : Color.incomeGreen)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
        )
    }

    private var overdueCard: some View {
        Group {
            if !overdueCustomers.isEmpty {
                VStack(spacing: 4) {
                    HStack {
                        Text("بدهی‌های معوق")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.textDark)
                        Spacer()
                        Text("\(Fmt.fa(String(overdueCustomers.count))) مشتری")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.grayText)
                    }
                    ForEach(overdueCustomers, id: \.customerId) { customer in
                        NavigationLink {
                            CustomerDetailView(customer: customer)
                        } label: {
                            HStack(spacing: 10) {
                                ZStack {
                                    Circle()
                                        .fill(Color.expenseRed.opacity(0.12))
                                        .frame(width: 34, height: 34)
                                    Image(systemName: "bell.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Color.expenseRed)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(customer.name)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(Color.textDark)
                                        .lineLimit(1)
                                    Text("بدهی \(Fmt.money(customer.totalDebt)) تومان")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.expenseRed)
                                }
                                Spacer()
                                Text("\(Fmt.fa(String(DebtReminder.daysSince(DebtReminder.lastActivity(of: customer))))) روز گذشته")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(Color.expenseRed)
                            }
                            .padding(.vertical, 7)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
                )
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundStyle(Color.grayText)
            TextField("جست‌وجوی مشتری...", text: $searchText)
                .font(.system(size: 14))
                .foregroundStyle(Color.textDark)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
        .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.2")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(Color.rose.opacity(0.4))
            Text("هنوز مشتری ثبت نشده")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.grayText)
            Text("با دکمه + مشتری‌های بوتیک را اضافه کنید")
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
}

// MARK: - ردیف مشتری

private struct CustomerRow: View {
    let customer: Customer
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.rose.opacity(0.14))
                    .frame(width: 44, height: 44)
                Text(String(customer.name.prefix(1)))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.rose)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(customer.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.textDark)
                    .lineLimit(1)
                Text(lastPurchaseText)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                if customer.totalDebt > 0 {
                    Text("بدهی \(Fmt.money(customer.totalDebt)) تومان")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.expenseRed)
                } else {
                    Text("تسویه کامل")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.incomeGreen)
                }
            }

            Menu {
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
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
        )
        .contentShape(Rectangle())
    }

    private var lastPurchaseText: String {
        guard let date = customer.lastDebtDate else { return "بدون خرید" }
        return "آخرین خرید: \(Fmt.dayLabel(date))"
    }
}

// MARK: - جزئیات مشتری

struct CustomerDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let customer: Customer

    @State private var showDebtEntry = false
    @State private var showPaymentEntry = false

    private var sortedEntries: [CustomerEntry] {
        customer.entries.sorted { $0.date > $1.date }
    }

    var body: some View {
        ZStack {
            Color.creamBackground.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    headerCard
                    actionButtons
                    historyCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 130)
            }
        }
        .navigationTitle(customer.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showDebtEntry) {
            AddCustomerEntryView(customer: customer, isDebt: true)
        }
        .sheet(isPresented: $showPaymentEntry) {
            AddCustomerEntryView(customer: customer, isDebt: false)
        }
    }

    private var headerCard: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.rose.opacity(0.14))
                    .frame(width: 58, height: 58)
                Text(String(customer.name.prefix(1)))
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color.rose)
            }
            Text(customer.name)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Color.textDark)
            if !customer.phone.isEmpty {
                Text(customer.phone)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.grayText)
            }
            if customer.totalDebt > 0 {
                Text("بدهی \(Fmt.money(customer.totalDebt)) تومان")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.expenseRed)
            } else {
                Text("تسویه کامل")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.incomeGreen)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .cardStyle()
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button {
                showDebtEntry = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 12, weight: .bold))
                    Text("فروش نسیه")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Color.rose)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.rose.opacity(0.12)))
            }
            Button {
                showPaymentEntry = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 12, weight: .bold))
                    Text("پرداخت قسط")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Color.incomeGreen)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.incomeGreen.opacity(0.12)))
            }
        }
    }

    private var historyCard: some View {
        VStack(spacing: 2) {
            HStack {
                Text("سابقه خرید و اقساط")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
                Text("\(Fmt.fa(String(customer.entries.count))) مورد")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }
            .padding(.bottom, 6)

            if sortedEntries.isEmpty {
                Text("هنوز خریدی ثبت نشده")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.grayText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            } else {
                ForEach(sortedEntries, id: \.persistentModelID) { entry in
                    HStack(spacing: 10) {
                        Image(systemName: entry.kind == .debt ? "arrow.down" : "arrow.up")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(entry.kind == .debt ? Color.rose : Color.incomeGreen))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.kind == .debt ? "فروش نسیه" : "پرداخت قسط")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.textDark)
                            if !entry.note.isEmpty {
                                Text(entry.note)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.grayText)
                                    .lineLimit(1)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(Fmt.money(entry.amount)) تومان")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(entry.kind == .debt ? Color.expenseRed : Color.incomeGreen)
                            Text(Fmt.dayLabel(entry.date))
                                .font(.system(size: 10))
                                .foregroundStyle(Color.grayText)
                        }
                        Button {
                            modelContext.delete(entry)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.expenseRed.opacity(0.8))
                        }
                    }
                    .padding(.vertical, 7)
                    if entry != sortedEntries.last {
                        Divider().opacity(0.5)
                    }
                }
            }
        }
        .cardStyle()
    }
}

// MARK: - افزودن نسیه یا قسط

struct AddCustomerEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let customer: Customer
    let isDebt: Bool

    @State private var amountText = ""
    @State private var note = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        HStack(spacing: 8) {
                            Image(systemName: isDebt ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(isDebt ? Color.rose : Color.incomeGreen)
                            Text(isDebt ? "ثبت فروش نسیه" : "ثبت پرداخت قسط")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Color.textDark)
                        }
                        .padding(.top, 10)

                        Text(customer.name)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.grayText)

                        fieldCard("مبلغ") {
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
                        fieldCard("یادداشت (اختیاری)") {
                            TextField("مثلاً: مانتو مشکی", text: $note)
                                .font(.system(size: 14))
                                .foregroundStyle(Color.textDark)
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
                            Text("ثبت")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(isDebt ? Color.rose : Color.incomeGreen)
                                        .shadow(color: Color.rose.opacity(0.3), radius: 10, y: 5)
                                )
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("انصراف") { dismiss() }
                }
            }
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

    private func save() {
        let amount = Double(Fmt.numericOnly(amountText))
        guard amount > 0 else {
            errorMessage = "لطفاً مبلغ را وارد کنید"
            return
        }
        let entry = CustomerEntry(
            kind: isDebt ? .debt : .payment,
            amount: amount,
            date: .now,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        entry.customer = customer
        modelContext.insert(entry)
        dismiss()
    }
}

// MARK: - افزودن/ویرایش مشتری

struct AddEditCustomerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let customer: Customer?

    @State private var name = ""
    @State private var phone = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        fieldCard("نام مشتری") {
                            TextField("مثلاً: خانم احمدی", text: $name)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
                        }
                        fieldCard("شماره تماس (اختیاری)") {
                            TextField("۰۹۱۲...", text: $phone)
                                .keyboardType(.phonePad)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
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
                            Text(customer == nil ? "ثبت مشتری" : "ذخیره تغییرات")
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
            .navigationTitle(customer == nil ? "مشتری جدید" : "ویرایش مشتری")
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
        guard let c = customer else { return }
        name = c.name
        phone = c.phone
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "لطفاً نام مشتری را وارد کنید"
            return
        }
        if let c = customer {
            c.name = trimmed
            c.phone = phone.trimmingCharacters(in: .whitespaces)
        } else {
            modelContext.insert(Customer(name: trimmed, phone: phone.trimmingCharacters(in: .whitespaces)))
        }
        dismiss()
    }
}
