//
//  SettingsView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query
    private var transactions: [Transaction]
    @Query
    private var products: [Product]
    @Query
    private var customers: [Customer]
    @Query
    private var checks: [Check]
    @Query
    private var bankSmsList: [BankSms]

    @AppStorage("checkReminderDays")
    private var reminderDays = 3

    @AppStorage("debtReminderDays")
    private var debtReminderDays = 7

    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var showImporter = false
    @State private var showFirstConfirm = false
    @State private var showFinalConfirm = false
    @State private var showTerms = false
    @State private var showContact = false
    @State private var message: String?
    @State private var messageIsError = false

    @State private var providers: [AIProvider] = []
    @State private var activeProviderID: UUID?
    @State private var editorDraft: AIProvider?
    @State private var editorIsNew = false
    @State private var testingID: UUID?
    @State private var testResults: [UUID: String] = [:]
    @State private var testFailedIDs: Set<UUID> = []
    @State private var showScanNotebook = false

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        return Fmt.fa(version)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        header
                        aiCard
                        backupCard
                        remindersCard
                        aboutCard
                        deleteRow
                        if let message {
                            Text(message)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(messageIsError ? Color.expenseRed : Color.incomeGreen)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 130)
                }
            }
        }
        .onAppear {
            AIProviderStore.migrateIfNeeded()
            providers = AIProviderStore.providers
            activeProviderID = AIProviderStore.activeID
        }
        .sheet(isPresented: $showShare) {
            if let shareURL {
                ActivityShareView(url: shareURL)
            }
        }
        .fileImporter(isPresented: $showImporter,
                      allowedContentTypes: [UTType.json],
                      allowsMultipleSelection: false) { result in
            handleRestore(result)
        }
        .alert("حذف کامل داده‌ها", isPresented: $showFirstConfirm) {
            Button("ادامه", role: .destructive) { showFinalConfirm = true }
            Button("انصراف", role: .cancel) {}
        } message: {
            Text("همه تراکنش‌ها، اجناس، مشتری‌ها و چک‌ها پاک می‌شوند. مرحله اول تأیید.")
        }
        .alert("تأیید نهایی", isPresented: $showFinalConfirm) {
            Button("حذف قطعی", role: .destructive) { deleteAll() }
            Button("انصراف", role: .cancel) {}
        } message: {
            Text("با این کار همه داده‌ها برای همیشه از بین می‌روند و قابل بازگشت نیستند.")
        }
        .sheet(isPresented: $showTerms) {
            InfoSheet(title: "قوانین و مقررات",
                      text: "تمام داده‌های این اپ فقط روی گوشی خودتان ذخیره می‌شود و به هیچ سروری ارسال نمی‌شود، به‌جز عکس دفتر فروش و فاکتور که برای تشخیص به سرویس هوش مصنوعی انتخابی شما فرستاده می‌شود.")
        }
        .sheet(isPresented: $showContact) {
            InfoSheet(title: "تماس با ما",
                      text: "برای گزارش مشکل یا پیشنهاد، از بخش Send Feedback همین اپ استفاده کنید یا در مخزن گیت‌هاب پروژه پیام بگذارید.")
        }
        .sheet(isPresented: $showScanNotebook) {
            ScanNotebookView()
        }
        .sheet(item: $editorDraft) { draft in
            AIProviderEditorSheet(
                provider: draft,
                isNew: editorIsNew,
                onSave: { saved in
                    if let idx = providers.firstIndex(where: { $0.id == saved.id }) {
                        providers[idx] = saved
                    } else {
                        providers.append(saved)
                        if activeProviderID == nil {
                            activeProviderID = saved.id
                        }
                    }
                    AIProviderStore.providers = providers
                    AIProviderStore.activeID = activeProviderID
                    editorDraft = nil
                },
                onDelete: { id in
                    providers.removeAll { $0.id == id }
                    if activeProviderID == id {
                        activeProviderID = providers.first?.id
                    }
                    AIProviderStore.providers = providers
                    AIProviderStore.activeID = activeProviderID
                    editorDraft = nil
                })
        }
        .onChange(of: reminderDays) { _, _ in
            Task { await CheckReminder.rescheduleAll(checks: checks) }
        }
        .onChange(of: debtReminderDays) { _, _ in
            Task { await DebtReminder.rescheduleAll(customers: customers) }
        }
    }

    // MARK: - سربرگ جمع‌وجور

    private var header: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [Color.rose, Color.roseDark],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 40, height: 40)
                    Image(systemName: "tshirt")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("سلام، صاحب بوتیک")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.textDark.opacity(0.8))
                    Text("تنظیمات اپ را همین‌جا بچینید")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.grayText)
                }
            }
            HStack {
                Text("تنظیمات")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
        }
    }

    // MARK: - هوش مصنوعی (سرویس‌ها و کلیدها)

    private var aiCard: some View {
        SectionCard(title: "هوش مصنوعی", icon: "sparkles") {
            if providers.isEmpty {
                Text("هنوز سرویسی اضافه نشده — برای اسکن دفتر و فاکتور یک سرویس و کلیدش را اضافه کنید.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.grayText)
            } else {
                ForEach(providers) { provider in
                    providerRow(provider)
                }
            }

            Button {
                editorIsNew = true
                editorDraft = AIProvider.make(kind: .openai)
            } label: {
                Label("افزودن سرویس جدید", systemImage: "plus")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.rose)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(Color.rose.opacity(0.12)))
            }

            Button {
                showScanNotebook = true
            } label: {
                Label("اسکن دفتر فروش", systemImage: "camera.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.grayText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(Color.grayText.opacity(0.08)))
            }
        }
    }

    private func providerRow(_ provider: AIProvider) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                Button {
                    activeProviderID = provider.id
                    AIProviderStore.activeID = provider.id
                } label: {
                    Image(systemName: activeProviderID == provider.id ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 16))
                        .foregroundStyle(activeProviderID == provider.id ? Color.incomeGreen : Color.grayText.opacity(0.45))
                }
                Button {
                    editorIsNew = false
                    editorDraft = provider
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(provider.displayName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.textDark)
                        Text(provider.model.isEmpty ? "مدل انتخاب نشده" : provider.model)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color.grayText)
                    }
                }
                Spacer()
                if testingID == provider.id {
                    ProgressView()
                        .scaleEffect(0.7)
                        .tint(Color.rose)
                } else {
                    Button {
                        testProvider(provider)
                    } label: {
                        Text("تست")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.rose)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.rose.opacity(0.12)))
                    }
                }
            }
            if let result = testResults[provider.id] {
                Text(result)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(testFailedIDs.contains(provider.id) ? Color.expenseRed : Color.incomeGreen)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, 5)
    }

    private func testProvider(_ provider: AIProvider) {
        testingID = provider.id
        testResults[provider.id] = nil
        testFailedIDs.remove(provider.id)
        Task {
            do {
                let text = try await AIClient.testConnection(provider)
                testResults[provider.id] = text
                testFailedIDs.remove(provider.id)
            } catch {
                let base = (error as? ScanError)?.errorDescription ?? "اتصال برقرار نشد"
                testResults[provider.id] = base
                testFailedIDs.insert(provider.id)
            }
            testingID = nil
        }
    }

    // MARK: - پشتیبان‌گیری

    private var backupCard: some View {
        SectionCard(title: "پشتیبان‌گیری", icon: "cloud.up.fill") {
            HStack(spacing: 8) {
                Button {
                    makeBackup()
                } label: {
                    Label("ساخت فایل پشتیبان", systemImage: "square.and.arrow.up")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.rose))
                }
                Button {
                    showImporter = true
                } label: {
                    Label("بازگردانی از فایل", systemImage: "arrow.down")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(Color.rose)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.rose.opacity(0.12)))
                }
            }
        }
    }

    // MARK: - یادآوری‌ها

    private var remindersCard: some View {
        SectionCard(title: "یادآوری‌ها", icon: "bell.fill") {
            stepperRow(label: "یادآوری چک (قبل از سررسید)",
                       value: reminderDays, range: 1...10) { reminderDays = $0 }
            Divider().opacity(0.4)
            stepperRow(label: "یادآوری بدهی مشتری",
                       value: debtReminderDays, range: 1...30) { debtReminderDays = $0 }
        }
    }

    private func stepperRow(label: String, value: Int, range: ClosedRange<Int>, onChange: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Color.textDark)
            Spacer()
            Button {
                if value - 1 >= range.lowerBound { onChange(value - 1) }
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.rose)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.rose.opacity(0.12)))
            }
            Text("\(Fmt.fa(String(value))) روز")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.textDark)
                .frame(minWidth: 52)
            Button {
                if value + 1 <= range.upperBound { onChange(value + 1) }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.rose)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.rose.opacity(0.12)))
            }
        }
        .padding(.vertical, 3)
    }

    // MARK: - درباره اپ

    private var aboutCard: some View {
        SectionCard(title: "درباره اپ", icon: "info.circle.fill") {
            aboutLink("دفتر مشتری‌ها") {
                CustomersView()
            }
            Divider().opacity(0.4)
            aboutRow(label: "نسخه اپلیکیشن") { Text(appVersion) }
            Divider().opacity(0.4)
            aboutLink("قوانین و مقررات") {
                InfoSheet(title: "قوانین و مقررات",
                          text: "تمام داده‌های این اپ فقط روی گوشی خودتان ذخیره می‌شود و به هیچ سروری ارسال نمی‌شود، به‌جز عکس دفتر فروش و فاکتور که برای تشخیص به سرویس هوش مصنوعی انتخابی شما فرستاده می‌شود.")
            }
            Divider().opacity(0.4)
            aboutLink("تماس با ما") {
                InfoSheet(title: "تماس با ما",
                          text: "برای گزارش مشکل یا پیشنهاد، از بخش Send Feedback همین اپ استفاده کنید یا در مخزن گیت‌هاب پروژه پیام بگذارید.")
            }
        }
    }

    private func aboutRow<Trailing: View>(label: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Color.textDark)
            Spacer()
            trailing()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func aboutLink<Destination: View>(_ label: String, @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            aboutRow(label: label) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.grayText)
            }
        }
    }

    // MARK: - حذف کامل

    private var deleteRow: some View {
        Button {
            showFirstConfirm = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "trash.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.expenseRed)
                Text("حذف کامل داده‌ها")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(Color.expenseRed)
                Spacer()
                Text("قابل بازگشت نیست")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.grayText)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.cardPink)
            )
        }
    }

    // MARK: - منطق

    private func makeBackup() {
        let payload = BackupManager.buildPayload(transactions: transactions,
                                                 products: products,
                                                 customers: customers,
                                                 checks: checks,
                                                 bankSms: bankSmsList)
        do {
            shareURL = try BackupManager.export(payload: payload)
            showShare = true
        } catch {
            messageIsError = true
            message = "ساخت فایل پشتیبان ناموفق بود"
        }
    }

    private func handleRestore(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let counts = try BackupManager.restore(from: url, context: modelContext)
                messageIsError = false
                message = "بازیابی کامل شد: \(Fmt.fa(String(counts.transactions))) تراکنش، \(Fmt.fa(String(counts.products))) جنس، \(Fmt.fa(String(counts.customers))) مشتری، \(Fmt.fa(String(counts.checks))) چک"
                Task { await CheckReminder.rescheduleAll(checks: checks) }
            } catch {
                messageIsError = true
                message = "فایل پشتیبان معتبر نیست یا خوانده نشد"
            }
        case .failure:
            messageIsError = true
            message = "بازگردانی انجام نشد"
        }
    }

    private func deleteAll() {
        BackupManager.deleteAll(context: modelContext)
        CheckReminder.clearAll()
        messageIsError = false
        message = "همه داده‌ها حذف شد"
    }
}

// MARK: - کارت جمع‌وجور

private struct SectionCard<Content: View>: View {
    let title: String
    let icon: String
    var iconTint: Color = .rose
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(iconTint)
                Text(title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
            }
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.15), radius: 6, y: 3)
        )
    }
}

// MARK: - فرم ارائه‌دهنده هوش مصنوعی

struct AIProviderEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let provider: AIProvider
    let isNew: Bool
    let onSave: (AIProvider) -> Void
    let onDelete: (UUID) -> Void

    @State private var kind: AIProviderKind
    @State private var apiKey: String
    @State private var model: String
    @State private var baseURL: String
    @State private var testing = false
    @State private var testResult: String?
    @State private var testFailed = false
    @State private var errorMessage: String?
    @State private var fetchedModels: [String] = []
    @State private var fetchingModels = false
    @State private var modelsError: String?

    init(provider: AIProvider, isNew: Bool, onSave: @escaping (AIProvider) -> Void, onDelete: @escaping (UUID) -> Void) {
        self.provider = provider
        self.isNew = isNew
        self.onSave = onSave
        self.onDelete = onDelete
        _kind = State(initialValue: provider.kind)
        _apiKey = State(initialValue: provider.apiKey)
        _model = State(initialValue: provider.model)
        _baseURL = State(initialValue: provider.baseURL)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        VStack(spacing: 8) {
                            ForEach(AIProviderKind.allCases) { k in
                                Button {
                                    kind = k
                                    model = k.defaultModel
                                    baseURL = k.defaultBaseURL
                                    fetchedModels = []
                                    modelsError = nil
                                } label: {
                                    HStack {
                                        Text(k.displayName)
                                            .font(.system(size: 12.5, weight: .semibold))
                                            .foregroundStyle(kind == k ? .white : Color.textDark)
                                        Spacer()
                                        if kind == k {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(kind == k ? Color.rose : Color.grayText.opacity(0.06))
                                    )
                                }
                            }
                        }
                        .padding(4)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))

                        field("کلید API") {
                            SecureField("کلید سرویس", text: $apiKey)
                                .font(.system(size: 13))
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                        field("مدل") {
                            HStack(spacing: 8) {
                                TextField(kind.defaultModel.isEmpty ? "مثلاً: gpt-4o" : kind.defaultModel, text: $model)
                                    .font(.system(size: 13))
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                if kind != .anthropic {
                                    Button {
                                        fetchModels()
                                    } label: {
                                        if fetchingModels {
                                            ProgressView().scaleEffect(0.6).tint(Color.rose)
                                        } else {
                                            Text("لیست مدل‌ها")
                                                .font(.system(size: 10.5, weight: .bold))
                                                .foregroundStyle(Color.rose)
                                        }
                                    }
                                    .disabled(apiKey.isEmpty || fetchingModels)
                                }
                            }
                        }
                        if let modelsError {
                            Text(modelsError)
                                .font(.system(size: 10.5))
                                .foregroundStyle(Color.expenseRed)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if !fetchedModels.isEmpty {
                            VStack(spacing: 4) {
                                Text("مدل‌های در دسترس — برای انتخاب لمس کنید")
                                    .font(.system(size: 10))
                                    .foregroundStyle(Color.grayText)
                                ForEach(fetchedModels.prefix(30), id: \.self) { m in
                                    Button {
                                        model = m
                                    } label: {
                                        HStack {
                                            Text(m)
                                                .font(.system(size: 11.5))
                                                .foregroundStyle(model == m ? Color.rose : Color.textDark)
                                            Spacer()
                                            if model == m {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(Color.rose)
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(model == m ? Color.rose.opacity(0.12) : Color.creamBackground)
                                        )
                                    }
                                }
                            }
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                        }
                        if kind == .custom {
                            field("آدرس پایه (Base URL)") {
                                TextField("مثلاً: https://openrouter.ai/api/v1", text: $baseURL)
                                    .font(.system(size: 13))
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.URL)
                            }
                        }

                        Button {
                            testNow()
                        } label: {
                            HStack(spacing: 6) {
                                if testing {
                                    ProgressView().scaleEffect(0.7).tint(Color.rose)
                                } else {
                                    Image(systemName: "bolt.horizontal.fill")
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                Text(testing ? "در حال تست..." : "تست اتصال")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            .foregroundStyle(Color.rose)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Color.rose.opacity(0.12)))
                        }
                        .disabled(testing)

                        if let testResult {
                            Text(testResult)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(testFailed ? Color.expenseRed : Color.incomeGreen)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(Color.expenseRed)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Button {
                            save()
                        } label: {
                            Text(isNew ? "افزودن سرویس" : "ذخیره تغییرات")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color.rose)
                                        .shadow(color: Color.rose.opacity(0.35), radius: 8, y: 4)
                                )
                        }

                        if !isNew {
                            Button(role: .destructive) {
                                onDelete(provider.id)
                                dismiss()
                            } label: {
                                Label("حذف این سرویس", systemImage: "trash")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Color.expenseRed)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Capsule().fill(Color.expenseRed.opacity(0.1)))
                            }
                        }
                    }
                    .padding(18)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle(isNew ? "سرویس جدید" : "ویرایش سرویس")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("انصراف") { dismiss() }
                }
            }
        }
    }

    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.grayText)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color(white: 0.7).opacity(0.15), radius: 6, y: 3)
        )
    }

    private func draftProvider() -> AIProvider {
        var p = provider
        p.kind = kind
        p.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        p.model = model.trimmingCharacters(in: .whitespacesAndNewlines)
        p.baseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        return p
    }

    private func fetchModels() {
        fetchingModels = true
        modelsError = nil
        fetchedModels = []
        let p = draftProvider()
        Task {
            do {
                fetchedModels = try await AIClient.listModels(p)
            } catch {
                modelsError = (error as? ScanError)?.errorDescription ?? error.localizedDescription
            }
            fetchingModels = false
        }
    }

    private func testNow() {
        let p = draftProvider()
        testing = true
        testResult = nil
        testFailed = false
        Task {
            do {
                testResult = try await AIClient.testConnection(p)
                testFailed = false
            } catch {
                testResult = (error as? ScanError)?.errorDescription ?? "اتصال برقرار نشد"
                testFailed = true
            }
            testing = false
        }
    }

    private func save() {
        if apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "کلید API را وارد کنید"
            return
        }
        if model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "نام مدل را وارد کنید"
            return
        }
        if kind == .custom && baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "آدرس پایه سرویس سفارشی را وارد کنید"
            return
        }
        onSave(draftProvider())
        dismiss()
    }
}

// MARK: - شیت متن اطلاعاتی

private struct InfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let text: String

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(Color.rose.opacity(0.14))
                                .frame(width: 52, height: 52)
                            Image(systemName: "info.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Color.rose)
                        }
                        Text(title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Color.textDark)
                        Text(text)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.grayText)
                            .lineSpacing(4)
                    }
                    .padding(20)
                    .padding(.top, 20)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("بستن") { dismiss() }
                }
            }
        }
    }
}
