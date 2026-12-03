//
//  ContentView.swift
//  بوتیک حسابدار
//

import SwiftUI

struct ContentView: View {
    private enum Tab: CaseIterable, Identifiable {
        case dashboard
        case products
        case reports
        case more

        var id: Self { self }

        var title: String {
            switch self {
            case .dashboard: return "داشبورد"
            case .products: return "محصولات"
            case .reports: return "گزارش‌ها"
            case .more: return "بیشتر"
            }
        }

        var icon: String {
            switch self {
            case .dashboard: return "house.fill"
            case .products: return "tshirt"
            case .reports: return "chart.bar.fill"
            case .more: return "ellipsis"
            }
        }
    }

    @State private var tab: Tab = .dashboard

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.creamBackground.ignoresSafeArea()

            switch tab {
            case .dashboard:
                DashboardView()
            case .products:
                ProductsView()
            case .reports:
                ReportsView()
            case .more:
                CustomersView()
            }

            tabBar
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases) { t in
                Button {
                    withAnimation(.spring(duration: 0.3)) { tab = t }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(t.title)
                            .font(.system(size: 10, weight: tab == t ? .semibold : .regular))
                    }
                    .foregroundStyle(tab == t ? Color.rose : Color.grayText.opacity(0.75))
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
            }
        }
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.regularMaterial)
        )
        .shadow(color: Color(white: 0.6).opacity(0.25), radius: 12, y: 6)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }
}
