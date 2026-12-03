//
//  Format.swift
//  بوتیک حسابدار
//

import SwiftUI

// MARK: - Theme Colors

extension Color {
    static let creamBackground = Color(red: 0.984, green: 0.965, blue: 0.945)
    static let rose = Color(red: 0.910, green: 0.369, blue: 0.482)
    static let roseDark = Color(red: 0.830, green: 0.278, blue: 0.400)
    static let incomeGreen = Color(red: 0.150, green: 0.620, blue: 0.380)
    static let expenseRed = Color(red: 0.880, green: 0.330, blue: 0.360)
    static let orangeWarm = Color(red: 0.950, green: 0.550, blue: 0.250)
    static let cardPink = Color(red: 0.965, green: 0.878, blue: 0.898)
    static let cardPeach = Color(red: 0.988, green: 0.918, blue: 0.878)
    static let cardBlush = Color(red: 0.976, green: 0.929, blue: 0.949)
    static let textDark = Color(red: 0.240, green: 0.220, blue: 0.240)
    static let grayText = Color(red: 0.560, green: 0.530, blue: 0.560)
}

extension View {
    func cardStyle() -> some View {
        self
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white)
            )
            .shadow(color: Color(white: 0.7).opacity(0.22), radius: 10, y: 5)
    }
}

// MARK: - Persian Formatting

enum Fmt {
    static let persianCalendar = Calendar(identifier: .persian)
    static let faLocale = Locale(identifier: "fa_IR")

    private static let digitMap: [Character: String] = [
        "0": "۰", "1": "۱", "2": "۲", "3": "۳", "4": "۴",
        "5": "۵", "6": "۶", "7": "۷", "8": "۸", "9": "۹",
        ",": "٬"
    ]

    /// Converts latin digits and separators to Persian digits.
    static func fa(_ text: String) -> String {
        text.map { digitMap[$0] ?? String($0) }.joined()
    }

    /// Extracts the integer value from a text field that may contain Persian or latin digits.
    static func numericOnly(_ text: String) -> Int {
        let persian = Array("۰۱۲۳۴۵۶۷۸۹")
        let arabic = Array("٠١٢٣٤٥٦٧٨٩")
        var result = ""
        for ch in text {
            if let idx = persian.firstIndex(of: ch) {
                result += String(idx)
            } else if let idx = arabic.firstIndex(of: ch) {
                result += String(idx)
            } else if ch.isNumber && ch.isASCII {
                result.append(ch)
            }
        }
        return Int(result) ?? 0
    }

    private static func grouped(_ digits: String) -> String {
        var out = ""
        let chars = Array(digits)
        for (i, c) in chars.enumerated() {
            if i > 0 && (chars.count - i) % 3 == 0 { out.append(",") }
            out.append(c)
        }
        return out
    }

    /// Formats an amount with Persian digits and thousands separators, e.g. ۱۲٬۴۵۰٬۰۰۰
    static func money(_ value: Double) -> String {
        let n = Int(value.rounded())
        let sign = n < 0 ? "-" : ""
        return sign + fa(grouped(String(abs(n))))
    }

    /// ۱۶ اردیبهشت
    static func persianDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = faLocale
        f.calendar = persianCalendar
        f.dateFormat = "d MMMM"
        return fa(f.string(from: date))
    }

    /// سه‌شنبه
    static func weekdayName(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = faLocale
        f.calendar = persianCalendar
        f.dateFormat = "EEEE"
        return f.string(from: date)
    }

    /// ۱۴:۲۳
    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = faLocale
        f.calendar = persianCalendar
        f.dateFormat = "HH:mm"
        return fa(f.string(from: date))
    }

    /// امروز / دیروز / ۱۴ اردیبهشت
    static func dayLabel(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "امروز" }
        if cal.isDateInYesterday(date) { return "دیروز" }
        return persianDate(date)
    }

    /// سه‌شنبه ۱۶ اردیبهشت
    static func fullPersianDate(_ date: Date) -> String {
        weekdayName(date) + " " + persianDate(date)
    }
}
