import SwiftUI

struct PrepaymentSimulatorSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let account: Account
    @Environment(\.dismiss) private var dismiss
    @State private var prepayAmount = ""

    private var emi: Double {
        account.emiAmount > 0 ? account.emiAmount : FinancialEngine.calculateEMI(
            principal: account.initialOutstandingBalance,
            annualRate: account.roi,
            tenureMonths: account.tenureRemaining
        )
    }

    private var impact: (newTenureMonths: Int, monthsSaved: Int, interestSaved: Double, newEMI: Double)? {
        guard let amount = Double(prepayAmount), amount > 0, amount < account.outstandingBalance else { return nil }
        return FinancialEngine.prepaymentImpact(
            outstanding: account.outstandingBalance,
            annualRate: account.roi,
            currentEMI: emi,
            prepayAmount: amount
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        // Current Loan Info
                        GlassCard(cornerRadius: 20, padding: 16) {
                            VStack(spacing: 14) {
                                HStack {
                                    Text("Outstanding:")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text(CurrencyFormatter.format(account.outstandingBalance, masked: vm.isMasked))
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.red)
                                }
                                HStack {
                                    Text("Current EMI:")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text(CurrencyFormatter.format(emi, masked: vm.isMasked))
                                        .font(.system(size: 15, weight: .bold))
                                }

                                Divider().background(.white.opacity(0.1))

                                TextField("Prepayment Amount", text: $prepayAmount)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding(.horizontal)

                        // Impact Results
                        if let result = impact {
                            GlassCard(cornerRadius: 20, padding: 16) {
                                VStack(spacing: 14) {
                                    Text("PREPAYMENT IMPACT")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    // Option 1: Reduce Tenure
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Option 1: Keep EMI, Reduce Tenure")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(.mint)

                                        HStack {
                                            impactStat(
                                                icon: "calendar.badge.minus",
                                                label: "Months Saved",
                                                value: "\(result.monthsSaved)",
                                                color: .mint
                                            )
                                            Spacer()
                                            impactStat(
                                                icon: "indianrupeesign.circle",
                                                label: "Interest Saved",
                                                value: CurrencyFormatter.format(result.interestSaved, masked: vm.isMasked),
                                                color: .green
                                            )
                                        }

                                        HStack {
                                            Text("New Tenure:")
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundColor(.secondary)
                                            Spacer()
                                            Text("\(result.newTenureMonths) months (\(result.newTenureMonths / 12)y \(result.newTenureMonths % 12)m)")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(.cyan)
                                        }
                                    }

                                    Divider().background(.white.opacity(0.1))

                                    // Option 2: Reduce EMI
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Option 2: Keep Tenure, Reduce EMI")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(.orange)

                                        HStack {
                                            Text("New EMI:")
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundColor(.secondary)
                                            Spacer()
                                            VStack(alignment: .trailing, spacing: 1) {
                                                Text(CurrencyFormatter.format(result.newEMI, masked: vm.isMasked))
                                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                                    .foregroundColor(.orange)
                                                Text("saved \(CurrencyFormatter.format(emi - result.newEMI, masked: vm.isMasked))/mo")
                                                    .font(.system(size: 9, weight: .medium))
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        Spacer()
                    }
                    .padding(.top, 12)
                }
            }
            .navigationTitle("Prepayment Simulator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(.cyan)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: prepayAmount)
        }
    }

    @ViewBuilder
    private func impactStat(icon: String, label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
}
