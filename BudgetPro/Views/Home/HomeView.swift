import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var vm: AppViewModel

    @State private var showNetWorthTooltip = false
    @State private var alertsExpanded = false
    @State private var recentExpanded = false
    @State private var scrollOffset: CGFloat = 0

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
                        overviewCard(title: "Spent", value: vm.monthlyExpense, color: .red)
                        Spacer()
                        overviewCard(title: "Income", value: vm.monthlyIncome, color: .green)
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

                // Recent Transactions
                RecentTransactionsCard(expanded: $recentExpanded)
            }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .coordinateSpace(name: "scroll")
        .onPreferenceChange(ScrollOffsetPreferenceKey.self) { scrollOffset = $0 }
    }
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
