//
//  BankMessagesView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct BankMessagesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \BankSms.receivedAt, order: .reverse)
    private var messages: [BankSms]

    @State private var editing: BankSms?

    private var pending: [BankSms] { messages.filter { !$0.isConfirmed } }
    private var confirmed: [BankSms] { messages.filter { $0.isConfirmed } }
    private var bankBalance: Double {
        confirmed.reduce(0.0) { $0 + ($1.isDeposit ? $1.amount : -$1.amount) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        topBar
                        hintCard
                        balanceCard

                        if pending.isEmpty {
                            emptyCard
                        } else {
                            sectionHeader("در انتظار تأیید", count: pending.count)
                            ForEach(pending) { message in
                                SmsCard(
                                    message: message,
                                    onConfirm: {
                                        message.isConfirmed = true
                                        message.confirmedAt = .now
                                    },
                                    onEdit: { editing = message },
                                    onDelete: { modelContext.delete(message) }
                                )
                            }
                        }

                        if !confirmed.isEmpty {
                            sectionHeader("ثبت‌شده‌ها", count: confirmed.count)
                            ForEach(confirmed) { message in
                                ConfirmedRow(message: message)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .sheet(item: $editing) { message in
                BankSmsEditSheet(sms: message)
            }
        }
    }

    private var topBar: some View {
        HStack {
            Spacer()
            Button("بستن") { dismiss() }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.grayText)
        }
    }

    private var hintCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.rose.opacity(0.12))
                    .frame(width: 42, height: 42)
                Image(systemName: "message.badge.filled.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.rose)
            }
            Text("پیامک بانکی را در اپ پیام‌ها انتخاب و اشتراک بزنید و «بوتیک حسابدار» را انتخاب کنید")
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.15), radius: 7, y: 3)
        )
    }

    private var balanceCard: some View {
        VStack(spacing: 6) {
            Text("موجودی بانکی")
                .font(.system(size: 13))
                .foregroundStyle(Color.grayText)
            Text(Fmt.money(bankBalance))
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("تومان")
                .font(.system(size: 11))
                .foregroundStyle(Color.grayText.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.cardBlush)
                .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
        )
    }

    private var emptyCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundStyle(Color.grayText.opacity(0.4))
            Text("پیامک بانکی جدیدی نیست")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .cardStyle()
    }

    private func sectionHeader(_ title: String, count: Int) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.textDark)
            Spacer()
            Text("\(Fmt.fa(String(count))) مورد")
                .font(.system(size: 11))
                .foregroundStyle(Color.grayText)
        }
        .padding(.top, 4)
    }
}

// MARK: - کارت پیامک در انتظار

private struct SmsCard: View {
    let message: BankSms
    let onConfirm: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    private var kindColor: Color { message.isDeposit ? Color.incomeGreen : Color.expenseRed }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(message.isDeposit ? "واریز" : "برداشت")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(kindColor))
                        Text(message.bank)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.grayText)
                    }
                    Text("\(Fmt.money(message.amount)) تومان")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(kindColor)
                    if !message.account.isEmpty {
                        Text("حساب \(message.account)")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.grayText)
                    }
                    Text("\(Fmt.dayLabel(message.receivedAt)) • \(Fmt.time(message.receivedAt))")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.grayText.opacity(0.7))
                }
                Spacer()
                VStack(spacing: 8) {
                    Button(action: onConfirm) {
                        Text("ثبت")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .background(
                                Capsule().fill(Color.rose)
                                    .shadow(color: Color.rose.opacity(0.3), radius: 6, y: 3)
                            )
                    }
                    Button(action: onEdit) {
                        Text("ویرایش")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.grayText)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.grayText.opacity(0.1)))
                    }
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.expenseRed)
                    }
                }
            }
        }
        .cardStyle()
        .contentShape(Rectangle())
        .onTapGesture { onEdit() }
    }
}

// MARK: - ردیف ثبت‌شده

private struct ConfirmedRow: View {
    let message: BankSms

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(Color.incomeGreen)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(message.isDeposit ? "واریز" : "برداشت") — \(message.bank)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textDark)
                Text("\(Fmt.money(message.amount)) تومان")
                    .font(.system(size: 12))
                    .foregroundStyle(message.isDeposit ? Color.incomeGreen : Color.expenseRed)
            }
            Spacer()
            Text(Fmt.dayLabel(message.confirmedAt ?? message.receivedAt))
                .font(.system(size: 10))
                .foregroundStyle(Color.grayText)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.7))
        )
    }
}

// MARK: - فرم ویرایش پیامک

struct BankSmsEditSheet: View {
    @Environment(\.dismiss) private var dismiss

    let sms: BankSms

    @State private var isDeposit = true
    @State private var amountText = ""
    @State private var bank = ""
    @State private var account = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        kindPicker
                        fieldCard("مبلغ") {
                            HStack(spacing: 8) {
                                TextField("۰", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 18, weight: .bold))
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
                        fieldCard("بانک") {
                            TextField("مثلاً: بانک ملت", text: $bank)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
                        }
                        fieldCard("شماره حساب / کارت") {
                            TextField("اختیاری", text: $account)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
                        }
                        Text(sms.smsText)
                            .font(.system(size: 11))
                            .foregroundStyle(Color.grayText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.creamBackground)
                            )
                        saveButton
                    }
                    .padding(20)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("ویرایش پیامک")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("انصراف") { dismiss() }
                }
            }
            .onAppear { populate() }
        }
    }

    private var kindPicker: some View {
        HStack(spacing: 4) {
            ForEach([true, false], id: \.self) { deposit in
                Button {
                    isDeposit = deposit
                } label: {
                    Text(deposit ? "واریز" : "برداشت")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isDeposit == deposit ? .white : Color.grayText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isDeposit == deposit ? (deposit ? Color.incomeGreen : Color.expenseRed) : Color.clear)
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
            sms.isDeposit = isDeposit
            sms.amount = Double(Fmt.numericOnly(amountText))
            sms.bank = bank.trimmingCharacters(in: .whitespaces)
            sms.account = account.trimmingCharacters(in: .whitespaces)
            dismiss()
        } label: {
            Text("ذخیره تغییرات")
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

    private func populate() {
        isDeposit = sms.isDeposit
        amountText = sms.amount == 0 ? "" : Fmt.money(sms.amount)
        bank = sms.bank
        account = sms.account
    }
}
