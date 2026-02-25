import SwiftUI

/// Category drill-down sheet showing transactions for a specific category
struct CategoryDetailsSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let categoryName: String
    @Environment(\.dismiss) private var dismiss

    private var transactions: [Transaction] {
        let (start, end) = vm.selectedCycleDates
        return vm.transactions.filter {
            $0.category == categoryName &&
            FinancialEngine.isInCycle($0.date, cycleStart: start, cycleEnd: end)
        }
        .sorted { $0.date > $1.date }
    }

    private var total: Double {
        transactions.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()

                ScrollView {
                    VStack(spacing: 10) {
                        // Total
                        GlassCard(cornerRadius: 20, padding: 16) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(categoryName)
                                        .font(.system(size: 18, weight: .bold))
                                    Text("\(transactions.count) transactions")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(CurrencyFormatter.format(total, masked: vm.isMasked))
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundColor(.red)
                            }
                        }
                        .padding(.horizontal)

                        // Transaction list
                        if transactions.isEmpty {
                            Text("No transactions this cycle")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .padding(.top, 40)
                        } else {
                            ForEach(transactions, id: \.id) { tx in
                                TransactionRow(transaction: tx, isMasked: vm.isMasked)
                                    .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.cyan)
                }
            }
        }
    }
}
