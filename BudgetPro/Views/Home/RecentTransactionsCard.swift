import SwiftUI

struct RecentTransactionsCard: View {
    @EnvironmentObject private var vm: AppViewModel
    @Binding var expanded: Bool

    private var recentTransactions: [Transaction] {
        let cycleTransactions = vm.transactions.filter {
            FinancialEngine.isInCurrentCycle($0.date, monthStartDate: vm.settings.monthStartDate)
        }
        .sorted { $0.date > $1.date }

        return Array(cycleTransactions.prefix(10))
    }

    var body: some View {
        GlassCard(cornerRadius: 20, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        expanded.toggle()
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    HStack {
                        Text("Recent")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                            .rotationEffect(.degrees(expanded ? 0 : -90))
                    }
                }

                if expanded {
                    if recentTransactions.isEmpty {
                        Text("No transactions this cycle")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    } else {
                        ForEach(recentTransactions, id: \.id) { tx in
                            TransactionRow(transaction: tx, isMasked: vm.isMasked)
                                .onTapGesture {
                                    vm.navigateToLogs(transactionId: tx.id)
                                }
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }
}
