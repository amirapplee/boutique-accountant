import Social

final class ShareViewController: SLComposeServiceViewController {

    private let appGroup = "group.com.boutique.accountant.shared"
    private let pendingKey = "pendingBankSms"

    struct Payload: Codable {
        var bank: String
        var isDeposit: Bool
        var amount: Double
        var account: String
        var smsText: String
        var receivedAt: Date
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        placeholder = "متن پیامک بانکی اینجا می‌آید"
    }

    override func isContentValid() -> Bool {
        return true
    }

    override func didSelectPost() {
        let text = textView?.text ?? ""
        if !text.isEmpty {
            save(parse(text))
        }
        self.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
    }

    override func configurationItems() -> [Any]! {
        return []
    }

    // MARK: - ذخیره در App Group

    private func save(_ payload: Payload) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        var list: [Payload] = []
        if let data = defaults.data(forKey: pendingKey),
           let decoded = try? JSONDecoder().decode([Payload].self, from: data) {
            list = decoded
        }
        list.append(payload)
        if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: pendingKey)
        }
    }

    // MARK: - تحلیل متن پیامک بانکی

    private func parse(_ raw: String) -> Payload {
        let latin = toLatinDigits(raw)

        return Payload(
            bank: extractBank(in: raw),
            isDeposit: detectDeposit(in: raw),
            amount: extractAmount(in: latin),
            account: extractAccount(in: latin),
            smsText: raw,
            receivedAt: Date()
        )
    }

    private func toLatinDigits(_ text: String) -> String {
        let persian = Array("۰۱۲۳۴۵۶۷۸۹")
        let arabic = Array("٠١٢٣٤٥٦٧٨٩")
        var out = ""
        for ch in text {
            if let idx = persian.firstIndex(of: ch) {
                out += String(idx)
            } else if let idx = arabic.firstIndex(of: ch) {
                out += String(idx)
            } else {
                out.append(ch)
            }
        }
        return out
    }

    private func detectDeposit(in text: String) -> Bool {
        let depositWords = ["واریز", "وصول", "سود", "انتقال وجه به", "شماره حواله"]
        let withdrawWords = ["برداشت", "خرید", "پرداخت", "کارمزد", "انتقال وجه از", "کسر"]

        var firstDeposit = Int.max
        var firstWithdraw = Int.max
        for w in depositWords {
            if let r = text.range(of: w) {
                firstDeposit = min(firstDeposit, text.distance(from: text.startIndex, to: r.lowerBound))
            }
        }
        for w in withdrawWords {
            if let r = text.range(of: w) {
                firstWithdraw = min(firstWithdraw, text.distance(from: text.startIndex, to: r.lowerBound))
            }
        }
        if firstDeposit == firstWithdraw { return false }
        return firstDeposit < firstWithdraw
    }

    private func firstNumber(in text: String) -> Double? {
        let regex = try? NSRegularExpression(pattern: "\\d[\\d,]*")
        let ns = text as NSString
        guard let match = regex?.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
              match.range.location != NSNotFound else { return nil }
        let token = ns.substring(with: match.range).replacingOccurrences(of: ",", with: "")
        return Double(token)
    }

    private func extractAmount(in latin: String) -> Double {
        let ns = latin as NSString
        let amountRange = ns.range(of: "مبلغ")
        if amountRange.location != NSNotFound && amountRange.location + amountRange.length < ns.length {
            let tail = ns.substring(from: amountRange.location + amountRange.length)
            if let value = firstNumber(in: tail) {
                return value
            }
        }
        let regex = try? NSRegularExpression(pattern: "\\d[\\d,]*")
        guard let matches = regex?.matches(in: latin, range: NSRange(location: 0, length: ns.length)),
              !matches.isEmpty else { return 0 }
        var largest = 0.0
        for m in matches {
            let token = ns.substring(with: m.range).replacingOccurrences(of: ",", with: "")
            if let v = Double(token), v > largest {
                largest = v
            }
        }
        return largest
    }

    private func extractAccount(in latin: String) -> String {
        let ns = latin as NSString
        for keyword in ["شماره کارت", "شماره حساب", "کارت", "حساب"] {
            let r = ns.range(of: keyword)
            if r.location != NSNotFound && r.location + r.length < ns.length {
                let tail = ns.substring(from: r.location + r.length)
                let regex = try? NSRegularExpression(pattern: "\\d{4,}")
                if let m = regex?.firstMatch(in: tail, range: NSRange(location: 0, length: (tail as NSString).length)),
                   m.range.location != NSNotFound {
                    return (tail as NSString).substring(with: m.range)
                }
            }
        }
        return ""
    }

    private func extractBank(in text: String) -> String {
        let banks = ["ملت", "ملی", "سامان", "پاسارگاد", "تجارت", "صادرات", "کشاورزی",
                     "سینا", "سپه", "رفاه", "مسکن", "شهر", "آینده", "انصار",
                     "قوامین", "کوثر", "دی", "خاورمیانه", "کارآفرین", "پارسیان", "گردشگری"]
        for bank in banks where text.contains(bank) {
            return "بانک \(bank)"
        }
        return "بانک"
    }
}