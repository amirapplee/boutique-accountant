//
//  DashboardView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData
import Charts

private struct DayPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

struct DashboardView: View {
    @Query(sort: \Transaction.date, order: .reverse)
    private var transactions: [Transaction]

    @Query(sort: \Customer.dateAdded, order: .reverse)
    private var customers: [Customer]

    @Query(sort: \Check.dueDate)
    private var checks: [Check]

    @Environment(\.modelContext) private var modelContext

    @State private var showAdd = false
    @State private var editing: Transaction?
    @State private var showBankMessages = false
    @State private var showChecks = false

    private var recent: [Transaction] { Array(transactions.prefix(4)) }

    // MARK: - محاسبات

    private var todaySales: Double {
        transactions
            .filter { $0.kind == .sale && Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.amount }
    }

    private var todayExpenses: Double {
        transactions
            .filter { $0.kind == .expense && Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.amount }
    }

    private var cashBalance: Double {
        transactions.reduce(0.0) { acc, t in
            switch t.kind {
            case .sale: return acc + t.amount
            case .purchase, .expense: return acc - t.amount
            }
        }
    }

    private var customerDebt: Double {
        customers.reduce(0.0) { $0 + $1.totalDebt }
    }

    private var debtStrip: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.rose.opacity(0.14))
                    .frame(width: 34, height: 34)
                Image(systemName: "person.2.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.rose)
            }
            Text("مجموع بدهی مشتری‌ها")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.textDark)
            Spacer()
            Text("\(Fmt.money(customerDebt)) تومان")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(customerDebt > 0 ? Color.expenseRed : Color.incomeGreen)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
        )
    }

    private var weekPoints: [DayPoint] {
        let cal = Calendar.current
        return (0..<7).compactMap { offset -> DayPoint? in
            guard let day = cal.date(byAdding: .day, value: -offset, to: cal.startOfDay(for: .now)) else {
                return nil
            }
            let value = transactions
                .filter { $0.kind == .sale && cal.isDate($0.date, inSameDayAs: day) }
                .reduce(0.0) { $0 + $1.amount }
            return DayPoint(date: day, value: value)
        }
        .reversed()
    }

    private var chartDomain: ClosedRange<Double> {
        let maxSale = weekPoints.map(\.value).max() ?? 0
        return maxSale == 0 ? 0...100_000 : 0...(maxSale * 1.15)
    }

    // MARK: - View

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        header
                        QuickSaleCard()
                        summaryCards
                        debtStrip
                        chartCard
                        TodaySalesCard()
                        recentCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 130)
                }
            }
            .overlay(alignment: .bottom) { addButton }
            .task {
                BankSmsStore.importPending(context: modelContext)
                await CheckReminder.rescheduleAll(checks: checks)
                await DebtReminder.rescheduleAll(customers: customers)
            }
            .sheet(isPresented: $showAdd) {
                AddEditTransactionView(editing: nil)
            }
            .sheet(item: $editing) { t in
                AddEditTransactionView(editing: t)
            }
            .sheet(isPresented: $showBankMessages) {
                BankMessagesView()
            }
            .sheet(isPresented: $showChecks) {
                ChecksView()
            }
        }
    }

    // MARK: - سربرگ

    private var header: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [Color.rose, Color.roseDark],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 52, height: 52)
                        .shadow(color: Color.rose.opacity(0.35), radius: 8, y: 4)
                    Image(systemName: "tshirt")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Button {
                    showChecks = true
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.cardPink)
                            .frame(width: 38, height: 38)
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.roseDark)
                    }
                }
                Button {
                    showBankMessages = true
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.cardPeach)
                            .frame(width: 38, height: 38)
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.orangeWarm)
                    }
                }
                VStack(alignment: .trailing, spacing: 3) {
                    Text("سلام، صاحب بوتیک")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.textDark.opacity(0.8))
                    Text("امروز هم بدرخشید ❤️")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.grayText)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("بوتیک حسابدار")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Text(Fmt.fullPersianDate(.now))
                    .font(.system(size: 14))
                    .foregroundStyle(Color.grayText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - کارت‌های خلاصه

    private var summaryCards: some View {
        HStack(spacing: 10) {
            summaryCard(title: "موجودی صندوق", value: cashBalance,
                        tint: .cardBlush, icon: "wallet.bifold.fill", iconColor: .roseDark)
            summaryCard(title: "هزینه امروز", value: todayExpenses,
                        tint: .cardPeach, icon: "creditcard.fill", iconColor: .orangeWarm)
            summaryCard(title: "فروش امروز", value: todaySales,
                        tint: .cardPink, icon: "bag.fill", iconColor: .rose)
        }
    }

    private func summaryCard(title: String, value: Double, tint: Color, icon: String, iconColor: Color) -> some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(iconColor)
                    .frame(width: 38, height: 38)
                    .shadow(color: iconColor.opacity(0.35), radius: 5, y: 3)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText)
            Text(Fmt.money(value))
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.textDark)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("تومان")
                .font(.system(size: 10))
                .foregroundStyle(Color.grayText.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 6)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(tint))
    }

    // MARK: - نمودار

    private var chartCard: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("روند فروش هفته")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Text("(تومان)")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Chart(weekPoints) { p in
                AreaMark(x: .value("روز", p.date), y: .value("فروش", p.value))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(colors: [Color.rose.opacity(0.35), Color.rose.opacity(0.03)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                LineMark(x: .value("روز", p.date), y: .value("فروش", p.value))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Color.rose)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                PointMark(x: .value("روز", p.date), y: .value("فروش", p.value))
                    .foregroundStyle(Color.roseDark)
                    .symbolSize(28)
            }
            .chartXAxis {
                AxisMarks(values: weekPoints.map(\.date)) { value in
                    AxisValueLabel {
                        if let d = value.as(Date.self) {
                            Text(Fmt.weekdayName(d))
                                .font(.system(size: 10))
                                .foregroundStyle(Color.grayText)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(Fmt.money(v))
                                .font(.system(size: 10))
                                .foregroundStyle(Color.grayText)
                        }
                    }
                    AxisGridLine().foregroundStyle(Color.grayText.opacity(0.15))
                }
            }
            .chartYScale(domain: chartDomain)
            .frame(height: 170)
            // محور روزها از چپ (قدیمی‌تر) به راست (امروز)، مطابق طراحی
            .environment(\.layoutDirection, .leftToRight)
        }
        .cardStyle()
    }

    // MARK: - تراکنش‌های اخیر

    private var recentCard: some View {
        VStack(spacing: 2) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("تراکنش‌های اخیر")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.textDark)
                }
                Spacer()
                NavigationLink {
                    AllTransactionsView()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 10, weight: .bold))
                        Text("مشاهده همه")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Color.rose)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.rose.opacity(0.12)))
                }
            }
            .padding(.bottom, 6)

            if recent.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 30))
                        .foregroundStyle(Color.grayText.opacity(0.45))
                    Text("هنوز تراکنشی ثبت نشده")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                    Text("با دکمه + اولین تراکنش را ثبت کنید")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.grayText.opacity(0.7))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            } else {
                ForEach(recent) { t in
                    TransactionRow(transaction: t)
                        .contentShape(Rectangle())
                        .onTapGesture { editing = t }
                    if t != recent.last {
                        Divider()
                            .opacity(0.5)
                    }
                }
            }
        }
        .cardStyle()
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
