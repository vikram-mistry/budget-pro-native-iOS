import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var vm: AppViewModel

    @State private var showNetWorthTooltip = false
    @State private var alertsExpanded = false
    @State private var recentExpanded = false
    @State private var scrollOffset: CGFloat = 0

    private let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM-yy"
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            // Sticky Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Budget Pro")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text(vm.cycleLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Month Selector Dropdown
                Menu {
                    ForEach(vm.availableMonths, id: \.self) { month in
                        Button {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                let cal = Calendar.current
                                let now = Date()
                                let nowComps = cal.dateComponents([.year, .month], from: now)
                                let monthComps = cal.dateComponents([.year, .month], from: month)
                                if nowComps.year == monthComps.year && nowComps.month == monthComps.month {
                                    vm.selectedMonth = nil
                                } else {
                                    vm.selectedMonth = month
                                }
                            }
                        } label: {
                            HStack {
                                Text(monthFormatter.string(from: month))
                                if isSelected(month) {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(vm.selectedMonthLabel)
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                }

                Button { vm.toggleMasking() } label: {
                    Image(systemName: vm.isMasked ? "eye.slash.fill" : "eye.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 10)
            .headerFade(scrollOffset: scrollOffset)

            ScrollView {
                VStack(spacing: 16) {
                    ScrollOffsetDetector()

                // Alerts Section
                if vm.totalAlertCount > 0 {
                    PaymentAlertsSection(expanded: $alertsExpanded)
                }

                // Net Worth Card
                NetWorthCard(showTooltip: $showNetWorthTooltip)

                // Overview Cards
                GlassCard(cornerRadius: 20, padding: 14) {
                    HStack(spacing: 12) {
                        overviewCard(title: "Spent", value: vm.selectedMonthExpense, color: .red)
                        Spacer()
                        overviewCard(title: "Income", value: vm.selectedMonthIncome, color: .green)
                    }
                }
                .padding(.horizontal)

                // Mini Widgets
                HStack(spacing: 12) {
                    MiniPieWidget()
                        .frame(maxWidth: .infinity)
                        .onTapGesture { vm.selectedTab = .budget }
                    MiniTrendWidget()
                        .frame(maxWidth: .infinity)
                        .onTapGesture { vm.selectedTab = .budget }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal)

                // 6-Month Analytics
                MonthlyAnalyticsChart()

                // Recent Transactions (always current month)
                RecentTransactionsCard(expanded: $recentExpanded)
            }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .coordinateSpace(name: "scroll")
        .onPreferenceChange(ScrollOffsetPreferenceKey.self) { scrollOffset = $0 }
    }
}

    private func isSelected(_ month: Date) -> Bool {
        let cal = Calendar.current
        let monthComps = cal.dateComponents([.year, .month], from: month)
        if let selected = vm.selectedMonth {
            let selectedComps = cal.dateComponents([.year, .month], from: selected)
            return monthComps.year == selectedComps.year && monthComps.month == selectedComps.month
        }
        // nil means current month
        let nowComps = cal.dateComponents([.year, .month], from: Date())
        return monthComps.year == nowComps.year && monthComps.month == nowComps.month
    }

    @ViewBuilder
    private func overviewCard(title: String, value: Double, color: Color) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                Text(CurrencyFormatter.format(value, masked: vm.isMasked))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
}

