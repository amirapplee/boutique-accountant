//
//  ReportPDF.swift
//  بوتیک حسابدار
//

import UIKit
import SwiftUI

enum ReportPDF {

    struct Numbers {
        var sales: Double = 0
        var expenses: Double = 0
        var profit: Double = 0
        var monthTitle = ""
        var breakdown: [(name: String, total: Double)] = []
        var bars: [(day: Int, sales: Double, expense: Double)] = []
    }

    // MARK: - محاسبات ماه (هم‌منبع با صفحه گزارش)

    static func numbers(monthOffset: Int, transactions: [Transaction], products: [Product]) -> Numbers {
        let cal = Fmt.persianCalendar
        let comps = cal.dateComponents([.year, .month], from: Date.now)
        var dc = DateComponents()
        dc.year = comps.year
        dc.month = comps.month
        dc.day = 1
        let first = cal.date(from: dc) ?? Date.now
        let monthStart = cal.date(byAdding: .month, value: monthOffset, to: first) ?? first
        let monthEnd = cal.date(byAdding: .month, value: 1, to: monthStart) ?? monthStart
        let monthTx = transactions.filter { $0.date >= monthStart && $0.date < monthEnd }

        var n = Numbers()
        n.sales = monthTx.filter { $0.kind == .sale }.reduce(0) { $0 + $1.amount }
        n.expenses = monthTx.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
        let cost = monthTx.filter { $0.kind == .sale && $0.productRef != nil }.reduce(0.0) { acc, t in
            if let ref = t.productRef, let p = products.first(where: { $0.productId == ref }) {
                return acc + Double(t.quantity) * p.buyPrice
            }
            return acc
        }
        n.profit = n.sales - cost - n.expenses

        let f = DateFormatter()
        f.locale = Fmt.faLocale
        f.calendar = Fmt.persianCalendar
        f.dateFormat = "MMMM yyyy"
        n.monthTitle = Fmt.fa(f.string(from: monthStart))

        var groups: [String: Double] = [:]
        for t in monthTx where t.kind == .expense {
            let key = t.category.isEmpty ? "متفرقه" : t.category
            groups[key, default: 0] += t.amount
        }
        n.breakdown = groups.sorted { $0.value > $1.value }.map { (name: $0.key, total: $0.value) }

        let days = cal.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        let comps2 = cal.dateComponents([.year, .month], from: monthStart)
        n.bars = (1...days).map { d -> (day: Int, sales: Double, expense: Double) in
            var dc2 = DateComponents()
            dc2.year = comps2.year
            dc2.month = comps2.month
            dc2.day = d
            let date = cal.date(from: dc2) ?? monthStart
            let s = monthTx.filter { $0.kind == .sale && cal.isDate($0.date, inSameDayAs: date) }.reduce(0.0) { $0 + $1.amount }
            let e = monthTx.filter { $0.kind == .expense && cal.isDate($0.date, inSameDayAs: date) }.reduce(0.0) { $0 + $1.amount }
            return (day: d, sales: s, expense: e)
        }
        return n
    }

    // MARK: - ساخت PDF

    static func generate(n: Numbers) -> URL? {
        let pageWidth: CGFloat = 595
        let pageHeight: CGFloat = 842
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            let g = ctx.cgContext
            let margin: CGFloat = 40
            let innerWidth = pageWidth - margin * 2

            func attributed(_ text: String, size: CGFloat, weight: UIFont.Weight, color: UIColor) -> NSAttributedString {
                let p = NSMutableParagraphStyle()
                p.alignment = .right
                p.baseWritingDirection = .rightToLeft
                return NSAttributedString(string: text, attributes: [
                    .font: UIFont.systemFont(ofSize: size, weight: weight),
                    .foregroundColor: color,
                    .paragraphStyle: p,
                ])
            }

            func draw(_ text: String, _ rect: CGRect, size: CGFloat, weight: UIFont.Weight = .regular, color: UIColor = UIColor(red: 0.24, green: 0.22, blue: 0.24, alpha: 1)) {
                attributed(text, size: size, weight: weight, color: color).draw(in: rect)
            }

            // پس‌زمینه
            g.setFillColor(UIColor(red: 0.984, green: 0.965, blue: 0.945, alpha: 1).cgColor)
            g.fill(CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))

            var y: CGFloat = 44
            draw("گزارش ماهانه بوتیک حسابدار", CGRect(x: margin, y: y, width: innerWidth, height: 34), size: 22, weight: .bold)
            y += 40
            draw("ماه: " + n.monthTitle, CGRect(x: margin, y: y, width: innerWidth, height: 22), size: 14, color: .gray)
            y += 34

            // کارت‌های خلاصه (فروش ماه راست‌ترین)
            let cardW = (innerWidth - 24) / 3
            let cards: [(String, Double, UIColor)] = [
                ("فروش ماه", n.sales, UIColor(red: 0.965, green: 0.878, blue: 0.898, alpha: 1)),
                ("هزینه‌ها", n.expenses, UIColor(red: 0.988, green: 0.918, blue: 0.878, alpha: 1)),
                ("سود خالص", n.profit, UIColor(red: 0.976, green: 0.929, blue: 0.949, alpha: 1)),
            ]
            for (i, card) in cards.enumerated() {
                let x = pageWidth - margin - cardW - CGFloat(i) * (cardW + 12)
                let rect = CGRect(x: x, y: y, width: cardW, height: 72)
                g.setFillColor(card.2.cgColor)
                UIBezierPath(roundedRect: rect, cornerRadius: 12).fill()
                draw(card.0, CGRect(x: rect.minX, y: rect.minY + 10, width: cardW - 16, height: 18), size: 11, color: .gray)
                draw(Fmt.money(card.1), CGRect(x: rect.minX + 8, y: rect.minY + 32, width: cardW - 16, height: 24), size: 15, weight: .bold)
            }
            y += 92

            // نمودار
            draw("فروش و هزینه روزهای ماه", CGRect(x: margin, y: y, width: innerWidth, height: 22), size: 14, weight: .semibold)
            y += 10
            let chartRect = CGRect(x: margin, y: y, width: innerWidth, height: 180)
            drawChart(g, bars: n.bars, in: chartRect)
            y += 198

            // تفکیک هزینه‌ها
            draw("تفکیک هزینه‌ها", CGRect(x: margin, y: y, width: innerWidth, height: 22), size: 14, weight: .semibold)
            y += 12
            if n.breakdown.isEmpty {
                draw("این ماه هزینه‌ای ثبت نشده", CGRect(x: margin, y: y, width: innerWidth, height: 20), size: 11, color: .gray)
            } else {
                let maxV = n.breakdown.first!.total
                let palette: [UIColor] = [
                    UIColor(red: 0.91, green: 0.369, blue: 0.482, alpha: 1),
                    UIColor(red: 0.95, green: 0.55, blue: 0.25, alpha: 1),
                    UIColor(red: 0.83, green: 0.278, blue: 0.4, alpha: 1),
                    UIColor(red: 0.62, green: 0.52, blue: 0.7, alpha: 1),
                ]
                for (i, row) in n.breakdown.enumerated() {
                    draw(row.name, CGRect(x: pageWidth / 2 + 8, y: y, width: pageWidth / 2 - margin - 8, height: 18), size: 11)
                    draw(Fmt.money(row.total) + " تومان", CGRect(x: margin, y: y, width: 130, height: 18), size: 11, weight: .semibold)
                    let track = CGRect(x: margin, y: y + 20, width: innerWidth, height: 6)
                    g.setFillColor(UIColor(white: 0.92, alpha: 1).cgColor)
                    UIBezierPath(roundedRect: track, cornerRadius: 3).fill()
                    let w = max(4, track.width * row.total / maxV)
                    g.setFillColor(palette[i % palette.count].cgColor)
                    UIBezierPath(roundedRect: CGRect(x: track.maxX - w, y: track.minY, width: w, height: 6), cornerRadius: 3).fill()
                    y += 38
                }
            }

            // امضا
            let f2 = DateFormatter()
            f2.locale = Fmt.faLocale
            f2.calendar = Fmt.persianCalendar
            f2.dateFormat = "d MMMM yyyy"
            draw("تاریخ گزارش: " + Fmt.fa(f2.string(from: Date.now)), CGRect(x: margin, y: pageHeight - 52, width: innerWidth, height: 20), size: 10, color: .gray)
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("boutique-report-\(Int(Date.now.timeIntervalSince1970)).pdf")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func drawChart(_ g: CGContext, bars: [(day: Int, sales: Double, expense: Double)], in rect: CGRect) {
        g.setFillColor(UIColor.white.cgColor)
        let bg = UIBezierPath(roundedRect: rect, cornerRadius: 12)
        bg.fill()
        g.setStrokeColor(UIColor(white: 0.9, alpha: 1).cgColor)
        g.setLineWidth(0.5)
        bg.stroke()

        let maxVal = max(bars.map { max($0.sales, $0.expense) }.max() ?? 0, 1)
        let count = max(bars.count, 1)
        let gap = rect.width / CGFloat(count)
        let bw = gap * 0.7
        let baseY = rect.maxY - 10

        for b in bars {
            let x = rect.minX + gap * CGFloat(b.day - 1) + (gap - bw) / 2
            let hs = CGFloat(b.sales / maxVal) * (rect.height - 30)
            let he = CGFloat(b.expense / maxVal) * (rect.height - 30)
            if hs > 0 {
                g.setFillColor(UIColor(red: 0.91, green: 0.369, blue: 0.482, alpha: 1).cgColor)
                g.fill(CGRect(x: x, y: baseY - hs, width: bw, height: hs))
            }
            if he > 0 {
                g.setFillColor(UIColor(red: 0.95, green: 0.55, blue: 0.25, alpha: 1).cgColor)
                g.fill(CGRect(x: x, y: baseY - hs - he, width: bw, height: he))
            }
        }

        g.setStrokeColor(UIColor(white: 0.85, alpha: 1).cgColor)
        g.setLineWidth(0.8)
        g.move(to: CGPoint(x: rect.minX, y: baseY))
        g.addLine(to: CGPoint(x: rect.maxX, y: baseY))
        g.strokePath()
    }
}
