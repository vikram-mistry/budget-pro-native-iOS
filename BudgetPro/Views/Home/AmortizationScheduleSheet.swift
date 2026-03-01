import SwiftUI

struct AmortizationScheduleSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let account: Account
    @Environment(\.dismiss) private var dismiss

    private var emi: Double {
        account.emiAmount > 0 ? account.emiAmount : FinancialEngine.calculateEMI(
            principal: account.initialOutstandingBalance,
            annualRate: account.roi,
            tenureMonths: account.tenureRemaining
        )
    }

    private var loanStart: Date {
        account.loanStartDate ?? account.createdAt
    }

    private var schedule: [FinancialEngine.AmortizationEntry] {
        FinancialEngine.amortizationSchedule(
            loanStartDate: loanStart,
            initialPrincipal: account.initialOutstandingBalance,
            initialRate: account.roi,
            emi: emi,
            tenureMonths: account.tenureRemaining,
            rateChanges: vm.rateChanges(for: account.name)
        )
    }

    private var totalInterest: Double {
        schedule.reduce(0) { $0 + $1.interest }
    }

    private var totalPayable: Double {
        schedule.reduce(0) { $0 + $1.emi }
    }

    private var currentMonthIndex: Int {
        let cal = Calendar.current
        let elapsed = cal.dateComponents([.month], from: loanStart, to: Date()).month ?? 0
        return max(0, elapsed)
    }

    private let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM yy"
        return f
    }()

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 16) {
                            // Summary
                            GlassCard(cornerRadius: 16, padding: 14) {
                                VStack(spacing: 10) {
                                    HStack {
                                        summaryItem(label: "Loan Amount", value: CurrencyFormatter.format(account.initialOutstandingBalance, masked: vm.isMasked))
                                        Spacer()
                                        summaryItem(label: "EMI", value: CurrencyFormatter.format(emi, masked: vm.isMasked))
                                    }
                                    Divider().background(.white.opacity(0.1))
                                    HStack {
                                        summaryItem(label: "Total Interest", value: CurrencyFormatter.format(totalInterest, masked: vm.isMasked), color: .red)
                                        Spacer()
                                        summaryItem(label: "Total Payable", value: CurrencyFormatter.format(totalPayable, masked: vm.isMasked), color: .orange)
                                    }
                                    HStack {
                                        summaryItem(label: "Rate", value: "\(String(format: "%.2f", account.roi))%", color: .cyan)
                                        Spacer()
                                        summaryItem(label: "Tenure", value: "\(account.tenureRemaining) months")
                                    }
                                }
                            }
                            .padding(.horizontal)

                            // Table Header
                            GlassCard(cornerRadius: 12, padding: 8) {
                                HStack(spacing: 0) {
                                    Text("#")
                                        .frame(width: 30, alignment: .leading)
                                    Text("Principal")
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                    Text("Interest")
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                    Text("Balance")
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                }
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.secondary)
                            }
                            .padding(.horizontal)

                            // Rows
                            LazyVStack(spacing: 2) {
                                ForEach(schedule, id: \.month) { entry in
                                    let isCurrent = entry.month == currentMonthIndex
                                    HStack(spacing: 0) {
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text("\(entry.month)")
                                                .font(.system(size: 10, weight: .semibold))
                                            Text(monthFormatter.string(from: entry.date))
                                                .font(.system(size: 7))
                                                .foregroundColor(.secondary)
                                        }
                                        .frame(width: 36, alignment: .leading)

                                        Text(formatCompact(entry.principal))
                                            .foregroundColor(.mint)
                                            .frame(maxWidth: .infinity, alignment: .trailing)
                                        Text(formatCompact(entry.interest))
                                            .foregroundColor(.red.opacity(0.8))
                                            .frame(maxWidth: .infinity, alignment: .trailing)
                                        Text(formatCompact(entry.outstanding))
                                            .frame(maxWidth: .infinity, alignment: .trailing)
                                    }
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        isCurrent ? Color.cyan.opacity(0.12) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 6)
                                    )
                                    .id(entry.month)
                                }
                            }
                            .padding(.horizontal, 4)
                        }
                        .padding(.top, 12)
                        .padding(.bottom, 40)
                    }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            withAnimation {
                                proxy.scrollTo(currentMonthIndex, anchor: .center)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Amortization Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        exportCSV()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14))
                            .foregroundColor(.cyan)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
    }

    // MARK: - CSV Export

    private func exportCSV() {
        let df = DateFormatter()
        df.dateFormat = "MMM yyyy"

        var csv = "Month,Date,EMI,Principal,Interest,Outstanding,Rate\n"
        for entry in schedule {
            csv += "\(entry.month),\(df.string(from: entry.date)),\(String(format: "%.2f", entry.emi)),\(String(format: "%.2f", entry.principal)),\(String(format: "%.2f", entry.interest)),\(String(format: "%.2f", entry.outstanding)),\(String(format: "%.2f", entry.rate))\n"
        }

        let filename = "\(account.name)_Amortization.csv"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try? csv.write(to: tempURL, atomically: true, encoding: .utf8)

        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = scene.windows.first(where: { $0.isKeyWindow }),
           let vc = window.rootViewController {
            let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
            vc.present(activityVC, animated: true)
        }
    }

    @ViewBuilder
    private func summaryItem(label: String, value: String, color: Color = .primary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(color)
        }
    }

    private func formatCompact(_ value: Double) -> String {
        if vm.isMasked { return "••••" }
        if value >= 10_000_000 { return String(format: "%.1fCr", value / 10_000_000) }
        if value >= 100_000 { return String(format: "%.1fL", value / 100_000) }
        if value >= 1_000 { return String(format: "%.0fk", value / 1_000) }
        return String(format: "%.0f", value)
    }
}
