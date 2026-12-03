//
//  AllTransactionsView.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

struct AllTransactionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse)
    private var transactions: [Transaction]

    @State private var editing: Transaction?

    private var sections: [(day: Date, items: [Transaction])] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: transactions) { cal.startOfDay(for: $0.date) }
        return grouped
            .map { (day: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        Group {
            if transactions.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.grayText.opacity(0.4))
                    Text("هنوز تراکنشی ثبت نشده")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.grayText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(sections, id: \.day) { section in
                        Section(Fmt.dayLabel(section.day)) {
                            ForEach(section.items) { item in
                                TransactionRow(transaction: item)
                                    .contentShape(Rectangle())
                                    .onTapGesture { editing = item }
                                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            modelContext.delete(item)
                                        } label: {
                                            Label("حذف", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }
            }
        }
        .background(Color.creamBackground)
        .navigationTitle("همه تراکنش‌ها")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { t in
            AddEditTransactionView(editing: t)
        }
    }
}
