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

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        return Fmt.fa(version)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.creamBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        header
                        backupCard
                        reminderCard
                        debtReminderCard
                        aboutCard
                        deleteCard
                        if let message {
                            Text(message)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(messageIsError ? Color.expenseRed : Color.incomeGreen)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 130)
                }
            }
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
                      text: "تمام داده‌های این اپ فقط روی گوشی خودتان ذخیره می‌شود و به هیچ سروری ارسال نمی‌شود، به‌جز عکس دفتر فروش که برای تشخیص دست‌خط به سرویس هوش مصنوعی فرستاده می‌شود. مسئولیت صحت ثبت داده‌ها بر عهده کاربر است.")
        }
        .sheet(isPresented: $showContact) {
            InfoSheet(title: "تماس با ما",
                      text: "برای گزارش مشکل یا پیشنهاد، از بخش Send Feedback همین اپ استفاده کنید یا در مخزن گیت‌هاب پروژه پیام بگذارید.")
        }
        .onChange(of: reminderDays) { _, _ in
            Task { await CheckReminder.rescheduleAll(checks: checks) }
        }
        .onChange(of: debtReminderDays) { _, _ in
            Task { await DebtReminder.rescheduleAll(customers: customers) }
        }
    }

    // MARK: - سربرگ

    private var header: some View {
        VStack(spacing: 14) {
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
                Text("تنظیمات")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.textDark)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - پشتیبان‌گیری

    private var backupCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("پشتیبان گیری")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.textDark)
                    Text("از اطلاعات خود نسخه پشتیبان بگیرید و در صورت نیاز آن را بازیابی کنید.")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.grayText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.rose.opacity(0.14))
                        .frame(width: 42, height: 42)
                    Image(systemName: "cloud.up.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.rose)
                }
            }

            Button {
                makeBackup()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                    Text("ساخت فایل پشتیبان و اشتراک گذاری")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.rose)
                        .shadow(color: Color.rose.opacity(0.35), radius: 10, y: 5)
                )
            }

            Button {
                showImporter = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 14, weight: .semibold))
                    Text("بازگردانی از فایل")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(Color.rose)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.rose.opacity(0.12))
                )
            }
        }
        .cardStyle()
    }

    // MARK: - یادآوری چک

    private var reminderCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("یادآوری چک")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.textDark)
                    Text("چند روز قبل از سررسید چک‌ها به شما یادآوری شود؟")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.grayText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.rose.opacity(0.14))
                        .frame(width: 42, height: 42)
                    Image(systemName: "bell.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.rose)
                }
            }

            HStack(spacing: 22) {
                Button {
                    if reminderDays > 1 { reminderDays -= 1 }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.rose)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.rose.opacity(0.12)))
                }
                Text("\(Fmt.fa(String(reminderDays))) روز")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.textDark)
                    .frame(minWidth: 70)
                Button {
                    if reminderDays < 10 { reminderDays += 1 }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.rose)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.rose.opacity(0.12)))
                }
            }
            .padding(.vertical, 8)
            .background(
                Capsule().fill(Color.creamBackground)
            )
            .padding(.horizontal, 40)

            Text("به شما \(Fmt.fa(String(reminderDays))) روز قبل از سررسید چک‌ها یادآوری ارسال خواهد شد.")
                .font(.system(size: 11))
                .foregroundStyle(Color.grayText)
        }
        .cardStyle()
    }

    // MARK: - یادآوری بدهی مشتری‌ها

    private var debtReminderCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("یادآوری بدهی مشتری‌ها")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.textDark)
                    Text("هر چند روز برای مشتریانی که بدهی دارند و فعالیتشان معطل شده یادآوری بیاید؟")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.grayText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.rose.opacity(0.14))
                        .frame(width: 42, height: 42)
                    Image(systemName: "person.badge.clock.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.rose)
                }
            }

            HStack(spacing: 22) {
                Button {
                    if debtReminderDays > 1 { debtReminderDays -= 1 }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.rose)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.rose.opacity(0.12)))
                }
                Text("\(Fmt.fa(String(debtReminderDays))) روز")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.textDark)
                    .frame(minWidth: 70)
                Button {
                    if debtReminderDays < 30 { debtReminderDays += 1 }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.rose)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.rose.opacity(0.12)))
                }
            }
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.creamBackground))
            .padding(.horizontal, 40)

            Text("هر \(Fmt.fa(String(debtReminderDays))) روز برای هر مشتری بدهکارِ معوق یک یادآوری ارسال می‌شود و کارت «بدهی‌های معوق» در تب مشتری‌ها نشان داده می‌شود.")
                .font(.system(size: 11))
                .foregroundStyle(Color.grayText)
        }
        .cardStyle()
    }

    // MARK: - درباره اپ

    private var aboutCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Text("درباره ی اپ")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.textDark)
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.rose.opacity(0.14))
                        .frame(width: 42, height: 42)
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.rose)
                }
            }

            NavigationLink {
                CustomersView()
            } label: {
                aboutRow(label: "دفتر مشتری‌ها") {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                }
            }
            Divider().opacity(0.5)
            aboutRow(label: "نسخه اپلیکیشن") { Text(appVersion) }
            Divider().opacity(0.5)
            Button {
                showTerms = true
            } label: {
                aboutRow(label: "قوانین و مقررات") {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                }
            }
            Divider().opacity(0.5)
            Button {
                showContact = true
            } label: {
                aboutRow(label: "تماس با ما") {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                }
            }
        }
        .cardStyle()
    }

    private func aboutRow<Trailing: View>(label: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.textDark)
            Spacer()
            trailing()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    // MARK: - حذف کامل

    private var deleteCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("حذف کامل داده ها")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.expenseRed)
                Text("با حذف اطلاعات، همه داده‌های شما برای همیشه پاک خواهند شد و قابل بازگشت نیستند.")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.grayText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.expenseRed.opacity(0.12))
                    .frame(width: 42, height: 42)
                Image(systemName: "trash.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.expenseRed)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.cardPink)
        )
        .contentShape(Rectangle())
        .onTapGesture { showFirstConfirm = true }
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

// MARK: - اشتراک‌گذاری فایل

struct ActivityShareView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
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
