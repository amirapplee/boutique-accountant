//
//  ReportsView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData
import Charts

private struct DayBar: Identifiable {
    let id = UUID()
    let day: Int
    let sales: Double
    let expense: Double
}

struct ReportsView: View {
    @Query(sort: \Transaction.date)
    private var transactions: [Transaction]
    @Query
    private var products: [Product]

    @State private var monthOffset = 0
    @State private var shareURL: URL?
    @State private var showShare = false

    // MARK: - مرزهای ماه شمسی

    private var monthStart: Date {
        let cal = Fmt.persianCalendar
        let comps = cal.dateComponents([.year, .month], from: Date.now)
        var dc = DateComponents()
        dc.year = comps.year
        dc.month = comps.month
        dc.day = 1
        let first = cal.date(from: dc) ?? Date.now
        return cal.date(byAdding: .month, value: monthOffset, to: first) ?? first
    }

    private var monthEnd: Date {
        Fmt.persianCalendar.date(byAdding: .month, value: 1, to: monthStart) ?? monthStart
    }

    private var daysInMonth: Int {
        Fmt.persianCalendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
    }

    private var monthLabel: String {
        let f = DateFormatter()
        f.locale = Fmt.faLocale
        f.calendar = Fmt.persianCalendar
        f.dateFormat = "MMMM yyyy"
        return Fmt.fa(f.string(from: monthStart))
    }

    // MARK: - محاسبات ماه

    private func transactionsBetween(_ start: Date, _ end: Date) -> [Transaction] {
        transactions.filter { $0.date >= start && $0.date < end }
    }

    private var monthTransactions: [Transaction] {
        transactionsBetween(monthStart, monthEnd)
    }

    private var monthSales: Double {
        monthTransactions.filter { $0.kind == .sale }.reduce(0) { $0 + $1.amount }
    }

    private var monthExpenses: Double {
        monthTransactions.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var costOfSold: Double {
        monthTransactions.filter { $0.kind == .sale && $0.productRef != nil }.reduce(0.0) { acc, t in
            if let ref = t.productRef, let p = products.first(where: { $0.productId == ref }) {
                return acc + Double(t.quantity) * p.buyPrice
            }
            return acc
        }
    }

    private var netProfit: Double {
        monthSales - costOfSold - monthExpenses
    }

    private var previousMonthSales: Double {
        let cal = Fmt.persianCalendar
        let prevStart = cal.date(byAdding: .month, value: -1, to: monthStart) ?? monthStart
        let prevEnd = cal.date(byAdding: .month, value: 1, to: prevStart) ?? prevStart
        return transactionsBetween(prevStart, prevEnd).filter { $0.kind == .sale }.reduce(0) { $0 + $1.amount }
    }

    private var performance: (text: String, color: Color) {
        let prev = previousMonthSales
        if prev == 0 { return ("ماه قبل فروشی ثبت نشده", Color.grayText) }
        let diff = (monthSales - prev) / prev
        if diff > 0.005 {
            let pct = Int((diff * 100).rounded())
            return ("\(Fmt.fa(String(pct)))٪ بیشتر از ماه قبل", Color.incomeGreen)
        }
        if diff < -0.005 {
            let pct = Int((-diff * 100).rounded())
            return ("\(Fmt.fa(String(pct)))٪ کمتر از ماه قبل", Color.expenseRed)
        }
        return ("همانند ماه قبل", Color.grayText)
    }

    private var dailyBars: [DayBar] {
        let cal = Fmt.persianCalendar
        let comps = cal.dateComponents([.year, .month], from: monthStart)
        return (1...daysInMonth).map { day -> DayBar in
            var dc = DateComponents()
            dc.year = comps.year
            dc.month = comps.month
            dc.day = day
            let date = cal.date(from: dc) ?? monthStart
            let sales = monthTransactions
                .filter { $0.kind == .sale && cal.isDate($0.date, inSameDayAs: date) }
                .reduce(0.0) { $0 + $1.amount }
            let expense = monthTransactions
                .filter { $0.kind == .expense && cal.isDate($0.date, inSameDayAs: date) }
                .reduce(0.0) { $0 + $1.amount }
            return DayBar(day: day, sales: sales, expense: expense)
        }
    }

    private var chartDomain: ClosedRange<Double> {
        let maxVal = dailyBars.map { max($0.sales, $0.expense) }.max() ?? 0
        return maxVal == 0 ? 0...100_000 : 0...(maxVal * 1.15)
    }

    private var axisDays: [Int] {
        var values = Array(stride(from: 1, through: daysInMonth, by: 5))
        if values.last != daysInMonth { values.append(daysInMonth) }
        return values
    }

    // MARK: - تفکیک هزینه‌ها

    private var expenseBreakdown: [(name: String, total: Double, color: Color)] {
        let palette: [Color] = [Color.rose, Color.orangeWarm, Color.roseDark,
                                Color(red: 0.62, green: 0.52, blue: 0.70)]
        let groups = Dictionary(grouping: monthTransactions.filter { $0.kind == .expense }) {
            $0.category.isEmpty ? "متفرقه" : $0.category
        }
        let rows = groups.map { (name: $0.key, total: $0.value.reduce(0.0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
        return rows.enumerated().map { index, row in
            (row.name, row.total, palette[index % palette.count])
        }
    }

    // MARK: - View

    var body: some View {
        ZStack {
            Color.creamBackground.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    monthPicker
                    summaryCards
                    performancePill
                    exportButton
                    chartCard
                    expenseCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 130)
            }
        }
        .sheet(isPresented: $showShare) {
            if let shareURL {
                ActivityShareView(url: shareURL)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("گزارش")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("سود و زیان ماهانه بوتیک")
                .font(.system(size: 14))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var monthPicker: some View {
        HStack {
            Button {
                withAnimation(.spring(duration: 0.25)) { monthOffset -= 1 }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.rose)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.rose.opacity(0.1)))
            }
            Spacer()
            Text(monthLabel)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.textDark)
            Spacer()
            Button {
                withAnimation(.spring(duration: 0.25)) { monthOffset += 1 }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(monthOffset < 0 ? Color.rose : Color.grayText.opacity(0.4))
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(monthOffset < 0 ? Color.rose.opacity(0.1) : Color.grayText.opacity(0.08)))
            }
            .disabled(monthOffset >= 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
        )
    }

    private var summaryCards: some View {
        HStack(spacing: 10) {
            summaryCard(title: "فروش ماه", value: monthSales, tint: .cardPink, icon: "bag.fill", iconColor: .rose)
            summaryCard(title: "هزینه‌ها", value: monthExpenses, tint: .cardPeach, icon: "creditcard.fill", iconColor: .orangeWarm)
            summaryCard(title: "سود خالص", value: netProfit, tint: .cardBlush, icon: "chart.line.uptrend.xyaxis", iconColor: .incomeGreen)
        }
    }

    private func summaryCard(title: String, value: Double, tint: Color, icon: String, iconColor: Color) -> some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(iconColor)
                    .frame(width: 34, height: 34)
                    .shadow(color: iconColor.opacity(0.35), radius: 5, y: 3)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText)
            Text(Fmt.money(value))
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(value < 0 ? Color.expenseRed : Color.textDark)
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

    private var performancePill: some View {
        HStack(spacing: 8) {
            Image(systemName: performance.color == Color.incomeGreen ? "arrow.up.right" : (performance.color == Color.expenseRed ? "arrow.down.right" : "equal"))
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(performance.color)
            Text(performance.text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(performance.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(
            Capsule().fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.15), radius: 7, y: 3)
        )
    }

    private var exportButton: some View {
        Button {
            exportPdf()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                Text("خروجی PDF و چاپ")
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundStyle(Color.rose)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color(white: 0.7).opacity(0.15), radius: 7, y: 3)
            )
        }
    }

    private func exportPdf() {
        let n = ReportPDF.numbers(monthOffset: monthOffset, transactions: transactions, products: products)
        guard let url = ReportPDF.generate(n: n) else {
            return
        }
        shareURL = url
        showShare = true
    }

    private var chartCard: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("فروش و هزینه روزهای ماه")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Text("(تومان)")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Chart(dailyBars) { d in
                BarMark(x: .value("روز", d.day), y: .value("فروش", d.sales))
                    .foregroundStyle(Color.rose)
                BarMark(x: .value("روز", d.day), y: .value("هزینه", d.expense))
                    .foregroundStyle(Color.orangeWarm)
            }
            .chartXAxis {
                AxisMarks(values: axisDays) { value in
                    AxisValueLabel {
                        if let v = value.as(Int.self) {
                            Text(Fmt.fa(String(v)))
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
            .frame(height: 180)
            .environment(\.layoutDirection, .leftToRight)
        }
        .cardStyle()
    }

    private var expenseCard: some View {
        VStack(spacing: 12) {
            HStack {
                Text("تفکیک هزینه‌ها")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
            if expenseBreakdown.isEmpty {
                Text("این ماه هزینه‌ای ثبت نشده")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.grayText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                ForEach(expenseBreakdown, id: \.name) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(row.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.textDark)
                            Spacer()
                            Text("\(Fmt.money(row.total)) تومان")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.textDark)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.grayText.opacity(0.1))
                                Capsule()
                                    .fill(row.color)
                                    .frame(width: max(6, geo.size.width * (row.total / max(expenseBreakdown.first!.total, 1))))
                            }
                        }
                        .frame(height: 8)
                    }
                }
            }
        }
        .cardStyle()
    }
}
