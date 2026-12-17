//
//  ScanNotebookView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData
import UIKit

// MARK: - دوربین

struct CameraPicker: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.onImage(img)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - جریان اسکن

struct ScanNotebookView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query
    private var products: [Product]

    private enum Step { case camera, analyzing, review }

    @State private var step: Step = .camera
    @State private var image: UIImage?
    @State private var items: [ScannedItem] = []
    @State private var errorMessage: String?
    @State private var showCamera = false
    @State private var showFullImage = false
    @State private var editingPayload: EditItemPayload?
    @State private var successMessage: String?
    @State private var ocrRawText = ""
    @State private var ocrFailed = false
    @State private var stepLog: [ScanStepLogEntry] = []

    struct EditItemPayload: Identifiable {
        let id = UUID()
        let item: ScannedItem?
    }

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    private var confirmedItems: [ScannedItem] {
        items.filter { $0.confirmed }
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
        .sheet(item: $editingPayload) { payload in
            EditItemSheet(item: payload.item) { newItem, deleted in
                applyEdit(newItem: newItem, deleted: deleted)
            }
        }
        .fullScreenCover(isPresented: $showFullImage) {
            fullImageCover
        }
    }

    // MARK: صبر برای دوربین

    private var waitingView: some View {
        VStack(spacing: 14) {
            Image(systemName: "book.closed")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(Color.rose.opacity(0.5))
            Text("دفتر فروش را در قاب دوربین بگیرید")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text("هر خط دفتر به جنس، تعداد و مبلغ تبدیل می‌شود")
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
                        .padding(.horizontal, 12)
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

    // MARK: در حال تحلیل

    private var analyzingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.4)
                .tint(Color.rose)
            Text("خواندن متن روی گوشی و اصلاح با هوش مصنوعی...")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.textDark)
            Text("متن عکس روی خود گوشی استخراج می‌شود؛ سریع‌تر و سبک‌تر")
                .font(.system(size: 12))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: بازبینی

    private var reviewView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                topBar
                titleBlock

                if let img = image {
                    photoCard(img)
                }

                if let errorMessage, items.isEmpty {
                    errorCard
                } else {
                    if ocrFailed {
                        OcrTextCard(text: $ocrRawText) {
                            retryFromText()
                        }
                        Button {
                            analyzeAgain()
                        } label: {
                            Label("تلاش مجدد با همان عکس", systemImage: "arrow.counterclockwise")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color.rose)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.rose.opacity(0.12)))
                        }
                    }
                    reviewCard
                    if !confirmedItems.isEmpty {
                        summaryCard
                    }
                    bottomButtons
                }

                if !stepLog.isEmpty && (errorMessage != nil || ocrFailed) {
                    ScanStepLogCard(entries: stepLog)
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
            Text("اسکن دفتر فروش")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Color.textDark)
            Text(Fmt.fullPersianDate(.now))
                .font(.system(size: 13))
                .foregroundStyle(Color.grayText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func photoCard(_ img: UIImage) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("عکس گرفته شده")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Text(Fmt.fullPersianDate(.now))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
                Text(Fmt.time(.now))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
                Button {
                    showFullImage = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11, weight: .semibold))
                        Text("نمایش بزرگتر")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Color.rose)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.rose.opacity(0.12)))
                }
            }
            Spacer()
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: 150, height: 110)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(Rectangle())
                .onTapGesture { showFullImage = true }
        }
        .cardStyle()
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
                    analyzeAgain()
                } label: {
                    Text("تلاش مجدد با همان عکس")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.rose)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.rose.opacity(0.12)))
                }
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
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.rose.opacity(0.12)))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    private var reviewCard: some View {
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
                    ScanRow(item: $item, onEdit: {
                        editingPayload = EditItemPayload(item: item)
                    })
                    if item.id != items.last?.id {
                        Divider().opacity(0.5)
                    }
                }
            }

            Button {
                editingPayload = EditItemPayload(item: nil)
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
        VStack(spacing: 10) {
            HStack {
                Text("جمع کل")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
            HStack(spacing: 0) {
                statCol("تعداد اجناس", Fmt.fa(String(confirmedItems.reduce(0) { $0 + $1.quantity })), color: .textDark)
                Divider().frame(height: 40).opacity(0.3)
                statCol("مبلغ کل فروش", "\(Fmt.money(confirmedItems.reduce(0.0) { $0 + $1.amount })) تومان", color: .textDark)
                Divider().frame(height: 40).opacity(0.3)
                statCol("سود تقریبی", approxProfitText, color: .incomeGreen)
            }
        }
        .cardStyle()
    }

    private var approxProfitText: String {
        var profit: Double = 0
        var matched = 0
        for item in confirmedItems {
            if let p = matchProduct(for: item.name) {
                profit += item.amount - Double(item.quantity) * p.buyPrice
                matched += 1
            }
        }
        if matched == 0 { return "—" }
        return "\(Fmt.money(profit)) تومان"
    }

    private func statCol(_ label: String, _ value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Color.grayText)
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bottomButtons: some View {
        HStack(spacing: 12) {
            Button {
                registerAll()
            } label: {
                Text("ثبت همه (\(Fmt.fa(String(confirmedItems.count))) مورد)")
                    .font(.system(size: 15, weight: .bold))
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
                        .font(.system(size: 18))
                    Text("عکس مجدد")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Color.rose)
                .frame(width: 104)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: Color(white: 0.7).opacity(0.18), radius: 8, y: 4)
                )
            }
        }
    }

    private var fullImageCover: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
            }
        }
        .onTapGesture { showFullImage = false }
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
        stepLog = []
        errorMessage = nil
        do {
            // مرحله ۱: متن روی خود گوشی — سریع و بدون اینترنت
            ocrRawText = try await NotebookScanner.recognizeTextOnDevice(image: img)
            stepLog.append(ScanStepLogEntry(title: "تشخیص متن روی گوشی (OCR)",
                                            ok: true,
                                            detail: "\(Fmt.fa(String(ocrRawText.count))) کاراکتر خوانده شد"))
        } catch {
            stepLog.append(ScanStepLogEntry(title: "تشخیص متن روی گوشی (OCR)",
                                            ok: false,
                                            detail: error.localizedDescription))
            ocrFailed = true
            errorMessage = "خواندن متن روی گوشی ناموفق بود. دوباره تلاش کنید یا دستی ثبت کنید."
            step = .review
            return
        }

        let providerName = AIProviderStore.active.map { "\($0.displayName) (\($0.model))" } ?? "سرویس تنظیم‌نشده"
        do {
            // مرحله ۲: اصلاح غلط‌ها و ساختاردهی با هوش مصنوعی (درخواست متنی سبک)
            items = try await NotebookScanner.analyzeText(ocrRawText)
            stepLog.append(ScanStepLogEntry(title: "اصلاح و ساختاردهی با هوش مصنوعی",
                                            ok: true,
                                            detail: providerName))
            errorMessage = nil
            ocrFailed = false
        } catch {
            stepLog.append(ScanStepLogEntry(title: "اصلاح و ساختاردهی با هوش مصنوعی",
                                            ok: false,
                                            detail: "\(providerName) — \(errorDetail(error))"))
            ocrFailed = true
            if case ScanError.missingKey = error {
                errorMessage = "متن روی گوشی خوانده شد؛ برای تبدیل خودکار از تنظیمات سرویس هوش مصنوعی را وصل کنید، متن را ویرایش و دوباره تحلیل کنید یا دستی ثبت کنید."
            } else {
                errorMessage = "تبدیل متن ناموفق بود. دلیل دقیق در گزارش مراحل آمده است. متن را ویرایش و دوباره تلاش کنید یا دستی ثبت کنید."
            }
        }
        step = .review
    }

    private func errorDetail(_ error: Error) -> String {
        if let scanError = error as? ScanError {
            return scanError.errorDescription ?? "نامشخص"
        }
        if error is DecodingError {
            return "پاسخ سرویس JSON معتبر نداشت و قابل تبدیل به ردیف‌ها نبود"
        }
        return error.localizedDescription
    }

    private func analyzeAgain() {
        guard image != nil else {
            retake()
            return
        }
        step = .analyzing
        Task { await analyze() }
    }

    private func retryFromText() {
        let text = ocrRawText
        step = .analyzing
        Task {
            do {
                items = try await NotebookScanner.analyzeText(text)
                ocrFailed = false
                errorMessage = nil
                stepLog.append(ScanStepLogEntry(title: "ارسال مجدد متن به هوش مصنوعی", ok: true, detail: nil))
            } catch {
                ocrFailed = true
                stepLog.append(ScanStepLogEntry(title: "ارسال مجدد متن به هوش مصنوعی", ok: false, detail: errorDetail(error)))
                errorMessage = "تحلیل متن ناموفق بود؛ متن را ویرایش و دوباره تلاش کنید یا دستی ثبت کنید."
            }
            step = .review
        }
    }

    private func retake() {
        image = nil
        items = []
        ocrRawText = ""
        ocrFailed = false
        stepLog = []
        errorMessage = nil
        successMessage = nil
        step = .camera
        if cameraAvailable { showCamera = true }
    }

    private func matchProduct(for name: String) -> Product? {
        let n = name.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return nil }
        return products.first { p in
            let pn = p.name.trimmingCharacters(in: .whitespaces)
            return pn.localizedCaseInsensitiveContains(n) || n.localizedCaseInsensitiveContains(pn)
        }
    }

    private func applyEdit(newItem: ScannedItem?, deleted: Bool) {
        guard let payload = editingPayload else { return }
        if let original = payload.item,
           let idx = items.firstIndex(where: { $0.id == original.id }) {
            if deleted {
                items.remove(at: idx)
            } else if let newItem = newItem {
                items[idx] = newItem
            }
        } else if let newItem = newItem, !deleted {
            items.append(newItem)
        }
        editingPayload = nil
    }

    private func registerAll() {
        for item in confirmedItems {
            let product = matchProduct(for: item.name)
            if let product {
                product.stock = max(0, product.stock - item.quantity)
            }
            modelContext.insert(
                Transaction(
                    kind: .sale,
                    amount: item.amount,
                    title: "فروش \(item.name)",
                    category: product?.category ?? "سایر",
                    date: .now,
                    quantity: item.quantity,
                    productRef: product?.productId
                )
            )
        }
        successMessage = "موارد با موفقیت ثبت شد"
        Task {
            try? await Task.sleep(nanoseconds: 800_000_000)
            dismiss()
        }
    }
}

// MARK: - ردیف مورد تشخیص‌شده

private struct ScanRow: View {
    @Binding var item: ScannedItem
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button {
                if item.isUncertain {
                    onEdit()
                } else {
                    item.confirmed.toggle()
                }
            } label: {
                Group {
                    if item.isUncertain {
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    } else if item.confirmed {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Image(systemName: "circle")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.grayText.opacity(0.6))
                    }
                }
                .frame(width: 30, height: 30)
                .background(
                    Circle().fill(
                        item.isUncertain ? Color.orangeWarm
                        : (item.confirmed ? Color.incomeGreen : Color.grayText.opacity(0.15))
                    )
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name.isEmpty ? "بدون نام" : item.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.textDark)
                    .lineLimit(1)
                if item.isUncertain {
                    Text("بررسی کنید")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.expenseRed)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.yellow.opacity(0.25)))
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .leading, spacing: 3) {
                Text("تعداد")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.grayText)
                Text(Fmt.fa(String(item.quantity)))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.textDark)
            }
            .frame(width: 42, alignment: .leading)

            VStack(alignment: .leading, spacing: 3) {
                Text("مبلغ")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.grayText)
                Text("\(Fmt.money(item.amount)) تومان")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(item.isUncertain ? Color.yellow.opacity(0.08) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture { onEdit() }
    }
}

// MARK: - فرم ویرایش مورد

struct EditItemSheet: View {
    @Environment(\.dismiss) private var dismiss

    let item: ScannedItem?
    let onSave: (ScannedItem, Bool) -> Void

    @State private var name = ""
    @State private var qtyText = ""
    @State private var amountText = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        fieldCard("نام جنس") {
                            TextField("نام جنس", text: $name)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.textDark)
                        }
                        fieldCard("تعداد") {
                            TextField("۱", text: $qtyText)
                                .keyboardType(.numberPad)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Color.textDark)
                                .onChange(of: qtyText) { _, newValue in
                                    let n = Fmt.numericOnly(newValue)
                                    qtyText = n == 0 ? "" : Fmt.fa(String(n))
                                }
                        }
                        fieldCard("مبلغ کل (تومان)") {
                            HStack(spacing: 8) {
                                TextField("۰", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 17, weight: .bold))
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
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.expenseRed)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Button {
                            save()
                        } label: {
                            Text("ذخیره")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color.rose)
                                        .shadow(color: Color.rose.opacity(0.35), radius: 10, y: 5)
                                )
                        }
                        if item != nil {
                            Button(role: .destructive) {
                                onSave(item!, true)
                                dismiss()
                            } label: {
                                Text("حذف مورد")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color.expenseRed)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .fill(Color.expenseRed.opacity(0.1))
                                    )
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle(item == nil ? "مورد جدید" : "ویرایش مورد")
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
        guard let it = item else {
            qtyText = "۱"
            return
        }
        name = it.name
        qtyText = Fmt.fa(String(it.quantity))
        amountText = it.amount == 0 ? "" : Fmt.money(it.amount)
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "نام جنس را وارد کنید"
            return
        }
        let qty = Fmt.numericOnly(qtyText)
        guard qty > 0 else {
            errorMessage = "تعداد را وارد کنید"
            return
        }
        let amount = Double(Fmt.numericOnly(amountText))
        guard amount > 0 else {
            errorMessage = "مبلغ را وارد کنید"
            return
        }
        let saved = ScannedItem(
            name: trimmedName,
            quantity: qty,
            amount: amount,
            confidence: item?.confidence ?? "high",
            confirmed: true
        )
        onSave(saved, false)
        dismiss()
    }
}
