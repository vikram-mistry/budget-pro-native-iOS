import SwiftUI

struct PaymentAlertsSection: View {
    @EnvironmentObject private var vm: AppViewModel
    @Binding var expanded: Bool

    var body: some View {
        GlassCard(cornerRadius: 20, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                // Header
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        expanded.toggle()
                    }
                } label: {
                    HStack {
                        Image(systemName: "bell.badge.fill")
                            .foregroundColor(.orange)
                        Text("Alerts (\(vm.totalAlertCount))")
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
                    // Recurring alerts
                    ForEach(vm.dueAlerts, id: \.title) { alert in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(alert.title)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.primary)
                                Text(alert.subtitle)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if let rule = alert.rule {
                                Button {
                                    vm.payRule(rule)
                                } label: {
                                    Text("Pay")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing),
                                            in: Capsule()
                                        )
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    // CC alerts
                    ForEach(vm.ccAlerts, id: \.name) { alert in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("💳 \(alert.name) Bill Due")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.primary)
                                Text("Outstanding: \(CurrencyFormatter.format(alert.balance, masked: vm.isMasked)) • Due \(alert.dueDay)\(FinancialEngine.ordinalSuffix(alert.dueDay))")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button {
                                vm.payCCBill(accountName: alert.name, balance: alert.balance)
                            } label: {
                                Text("Pay Bill")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        LinearGradient(colors: [.cyan, .indigo], startPoint: .leading, endPoint: .trailing),
                                        in: Capsule()
                                    )
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding(.horizontal)
    }
}
