//
//  ScanInvoiceView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData
import UIKit

struct ScannedInvoiceItem: Identifiable, Equatable {
    var id = UUID()
    var name: String
    var code: String
    var quantity: Int
    var unitPrice: Double
    var include: Bool = true
}

struct ScanInvoiceView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query
    private var products: [Product]

    private enum Step { case camera, analyzing, review }

    @State private var step: Step = .camera
    @State private var image: UIImage?
    @State private var items: [ScannedInvoiceItem] = []
    @State private var invoiceTotalText = ""
    @State private var errorMessage: String?
    @State private var showCamera = false
    @State private var successMessage: String?

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    private var confirmedItems: [ScannedInvoiceItem] {
        items.filter { $0.include && !$0.name.trimmingCharacters(in: .whitespaces).isEmpty && $0.quantity > 0 }
    }

    private var totalQuantity: Int {
        confirmedItems.reduce(0) { $0 + $1.quantity }
    }

    var body: some View {
        ZStack {
            Color.creamBackground.ignoresSafeArea()

            switch step {
            case .camera:
                waitingView
            case .analyzing:
                analyzingView
            case .review:
                reviewView
            }
        }
        .onAppear {
            if cameraAvailable { showCamera = true }
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker { img in handleImage(img) }
        }
    }

    // MARK: - صبر برای دوربین

    private var waitingView: some View {
        VStack(spacing: 14) {
            Image(systemName: "doc.badge.plus")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(Color.rose.opacity(0.5))
            Text("فاکتور ورودی را در قاب دوربین بگیرید")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("نام، کد مدل، تعداد و جمع کل به‌طور خودکار استخراج می‌شود")
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText)

            HStack(spacing: 12) {
                Button {
                    showCamera = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "camera.fill")
                        Text("عکس مجدد")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.rose)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Capsule().fill(Color.rose.opacity(0.12)))
                }
                GalleryPickerButton { img in
                    handleImage(img)
                }
                Button {
                    items = []
                    errorMessage = nil
                    step = .review
                } label: {
                    Text("ورود دستی")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(Color.white))
                }
            }

            if !cameraAvailable {
                Text("دوربین در دسترس نیست")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - در حال تحلیل

    private var analyzingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.4)
                .tint(Color.rose)
            Text("در حال خواندن فاکتور...")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.textDark)
            Text("هوش مصنوعی ردیف‌های فاکتور را تشخیص می‌دهد")
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - بازبینی

    private var reviewView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                topBar
                titleBlock

                if let img = image {
                    HStack {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 110, height: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Spacer()
                    }
                    .padding(.horizontal, 2)
                }

                if let errorMessage, items.isEmpty {
                    errorCard
                } else {
                    itemsCard
                    summaryCard
                    bottomButtons
                }

                if let successMessage {
                    Text(successMessage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.incomeGreen)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                if image != nil || !items.isEmpty {
                    retake()
                } else {
                    dismiss()
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.rose)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color.rose.opacity(0.12)))
            }
            Spacer()
            Button("لغو") { dismiss() }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.grayText)
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("فاکتور ورودی")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text(Fmt.fullPersianDate(.now))
                .font(.system(size: 13))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var errorCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 26))
                .foregroundStyle(Color.orangeWarm)
            Text(errorMessage ?? "")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.textDark)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button {
                    retake()
                } label: {
                    Text("عکس مجدد")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.white))
                }
                GalleryPickerButton { img in
                    handleImage(img)
                }
                Button {
                    errorMessage = nil
                } label: {
                    Text("ورود دستی")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.rose)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.rose.opacity(0.12)))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    private var itemsCard: some View {
        VStack(spacing: 6) {
            HStack {
                Text("موارد تشخیص داده شده")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
                Text("\(Fmt.fa(String(confirmedItems.count))) مورد")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }
            .padding(.bottom, 4)

            if items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 30))
                        .foregroundStyle(Color.grayText.opacity(0.4))
                    Text("موردی ثبت نشده")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.grayText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            } else {
                ForEach($items) { $item in
                    InvoiceItemRow(item: $item, onDelete: {
                        if let idx = items.firstIndex(where: { $0.id == item.id }) {
                            items.remove(at: idx)
                        }
                    })
                }
            }

            Button {
                items.append(ScannedInvoiceItem(name: "", code: "", quantity: 1, unitPrice: 0))
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                    Text("افزودن مورد دستی")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Color.grayText)
                .padding(.vertical, 8)
            }
        }
        .cardStyle()
    }

    private var summaryCard: some View {
        VStack(spacing: 12) {
            HStack {
                Text("جمع کل")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
            HStack {
                Text("جمع تعداد اجناس")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.grayText)
                Spacer()
                Text(Fmt.fa(String(totalQuantity)))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.textDark)
            }
            HStack(spacing: 8) {
                Text("جمع کل فاکتور")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.grayText)
                Spacer()
                TextField("۰", text: $invoiceTotalText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.leading)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.textDark)
                    .frame(width: 130)
                    .onChange(of: invoiceTotalText) { _, newValue in
                        let n = Fmt.numericOnly(newValue)
                        invoiceTotalText = n == 0 ? "" : Fmt.money(Double(n))
                    }
                Text("تومان")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
            }
        }
        .cardStyle()
    }

    private var bottomButtons: some View {
        HStack(spacing: 12) {
            Button {
                registerInvoice()
            } label: {
                Text("افزودن به موجودی و ثبت")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.rose)
                            .shadow(color: Color.rose.opacity(0.4), radius: 10, y: 5)
                    )
            }
            .disabled(confirmedItems.isEmpty)
            .opacity(confirmedItems.isEmpty ? 0.5 : 1)

            Button {
                retake()
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 16))
                    Text("عکس مجدد")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(Color.rose)
                .frame(width: 78)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
                )
            }

            GalleryPickerButton { img in
                handleImage(img)
            }
        }
    }

    // MARK: - منطق

    private func handleImage(_ img: UIImage) {
        image = img
        step = .analyzing
        Task { await analyze() }
    }

    private func analyze() async {
        guard let img = image else {
            step = .camera
            return
        }
        do {
            let result = try await analyzeInvoice(image: img)
            items = result.items
            if result.total > 0 {
                invoiceTotalText = Fmt.money(result.total)
            }
            errorMessage = nil
            step = .review
        } catch {
            items = []
            if case ScanError.missingKey = error {
                errorMessage = "کلید هوش مصنوعی (OpenAI) در اپ تنظیم نشده است. با ورود دستی می‌توانید ردیف‌ها را اضافه کنید."
            } else {
                errorMessage = "خواندن فاکتور ناموفق بود. دوباره تلاش کنید یا از ورود دستی استفاده کنید."
            }
            step = .review
        }
    }

    private func retake() {
        image = nil
        items = []
        invoiceTotalText = ""
        errorMessage = nil
        successMessage = nil
        step = .camera
        if cameraAvailable { showCamera = true }
    }

    private func matchProduct(for name: String, code: String) -> Product? {
        let n = name.trimmingCharacters(in: .whitespaces)
        let c = code.trimmingCharacters(in: .whitespaces)
        if !c.isEmpty {
            if let byCode = products.first(where: { !$0.code.isEmpty && $0.code == c }) {
                return byCode
            }
        }
        guard !n.isEmpty else { return nil }
        return products.first { p in
            let pn = p.name.trimmingCharacters(in: .whitespaces)
            return pn.localizedCaseInsensitiveContains(n) || n.localizedCaseInsensitiveContains(pn)
        }
    }

    private func registerInvoice() {
        for item in confirmedItems {
            let name = item.name.trimmingCharacters(in: .whitespaces)
            let product = matchProduct(for: name, code: item.code)
            let lineAmount = item.unitPrice * Double(item.quantity)
            if let product {
                product.stock += item.quantity
                if product.buyPrice == 0 && item.unitPrice > 0 {
                    product.buyPrice = item.unitPrice
                }
                modelContext.insert(
                    Transaction(kind: .purchase,
                                amount: lineAmount,
                                title: "خرید \(product.name)",
                                category: product.category,
                                date: .now,
                                quantity: item.quantity,
                                productRef: product.productId)
                )
            } else {
                let p = Product(name: name,
                                category: "سایر",
                                code: item.code.trimmingCharacters(in: .whitespaces),
                                buyPrice: item.unitPrice,
                                sellPrice: 0,
                                stock: item.quantity)
                modelContext.insert(p)
                modelContext.insert(
                    Transaction(kind: .purchase,
                                amount: lineAmount,
                                title: "خرید \(name)",
                                category: "سایر",
                                date: .now,
                                quantity: item.quantity,
                                productRef: p.productId)
                )
            }
        }
        successMessage = "موجودی به‌روز شد و خرید ثبت گردید"
        Task {
            try? await Task.sleep(nanoseconds: 800_000_000)
            dismiss()
        }
    }
}

// MARK: - تحلیل هوش مصنوعی فاکتور

private struct InvoiceLineDTO: Codable {
    let name: String
    let code: String?
    let quantity: Int
    let unitPrice: Double?
}

private struct InvoicePayloadDTO: Codable {
    let items: [InvoiceLineDTO]
    let total: Double
}

private struct ChatResponseDTO: Codable {
    struct Message: Codable { let content: String }
    struct Choice: Codable { let message: Message }
    let choices: [Choice]
}

private func analyzeInvoice(image: UIImage) async throws -> (items: [ScannedInvoiceItem], total: Double) {
    guard let key = ApiKeyManager.shared.get(key: "AI_VISION_API_KEY"), !key.isEmpty else {
        throw ScanError.missingKey
    }
    guard let jpeg = ImageStore.jpegData(from: image) else {
        throw ScanError.encoding
    }
    let base64 = jpeg.base64EncodedString()

    let prompt = """
    این عکس یک فاکتور خرید از تأمین‌کننده برای بوتیک پوشاک زنانه است. \
    ردیف‌های فاکتور را بخوان و برای هر ردیف: نام جنس، کد مدل (در صورت وجود)، تعداد و قیمت واحد هر عدد (در صورت وجود) را استخراج کن. \
    جمع کل فاکتور را هم استخراج کن. \
    فقط و فقط یک JSON معتبر بده بدون توضیح اضافه با این ساختار: \
    {"items":[{"name":"نام جنس","code":"کد مدل یا رشته خالی","quantity":تعداد,"unitPrice":قیمت واحد به تومان}],"total":جمع کل فاکتور به تومان} \
    اعداد ممکن است با رقم فارسی باشند؛ به عدد لاتین تبدیل کن. \
    اگر مقداری ناخوانا بود بهترین حدس را بزن.
    """

    let body: [String: Any] = [
        "model": "gpt-4o",
        "messages": [[
            "role": "user",
            "content": [
                ["type": "text", "text": prompt],
                ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64)"]]
            ]
        ]],
        "response_format": ["type": "json_object"],
        "max_tokens": 2000
    ]

    var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
    request.httpMethod = "POST"
    request.timeoutInterval = 90
    request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, response) = try await URLSession.shared.data(for: request)
    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
        let detail = String(data: data, encoding: .utf8) ?? ""
        throw ScanError.service("خطای سرویس (\(http.statusCode)) \(detail.prefix(140))")
    }

    let chat = try JSONDecoder().decode(ChatResponseDTO.self, from: data)
    guard let content = chat.choices.first?.message.content else {
        throw ScanError.badResponse
    }
    let payload = try JSONDecoder().decode(InvoicePayloadDTO.self, from: Data(content.utf8))
    let items = payload.items.map { dto in
        ScannedInvoiceItem(name: dto.name,
                           code: dto.code ?? "",
                           quantity: max(1, dto.quantity),
                           unitPrice: dto.unitPrice ?? 0)
    }
    return (items, payload.total)
}

// MARK: - ردیف مورد فاکتور

private struct InvoiceItemRow: View {
    @Binding var item: ScannedInvoiceItem
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    item.include.toggle()
                } label: {
                    Image(systemName: item.include ? "checkmark" : "circle")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(item.include ? .white : Color.grayText.opacity(0.6))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(item.include ? Color.incomeGreen : Color.grayText.opacity(0.15)))
                }
                TextField("نام جنس", text: $item.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.textDark)
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.expenseRed.opacity(0.8))
                }
            }
            HStack(spacing: 8) {
                Text("کد")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.grayText)
                TextField("—", text: $item.code)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.textDark)
                    .frame(width: 70)
                Text("تعداد")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.grayText)
                TextField("۱", text: Binding(
                    get: { item.quantity == 0 ? "" : Fmt.fa(String(item.quantity)) },
                    set: { item.quantity = Fmt.numericOnly($0) }
                ))
                .keyboardType(.numberPad)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.textDark)
                .frame(width: 48)
                Text("قیمت واحد")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.grayText)
                TextField("۰", text: Binding(
                    get: { item.unitPrice == 0 ? "" : Fmt.money(item.unitPrice) },
                    set: { item.unitPrice = Double(Fmt.numericOnly($0)) }
                ))
                .keyboardType(.numberPad)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.textDark)
                .frame(width: 90)
                Text("تومان")
                    .font(.system(size: 9))
                    .foregroundStyle(Color.grayText)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(item.include ? Color.white : Color.grayText.opacity(0.06))
        )
    }
}
