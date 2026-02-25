import SwiftUI

/// Read-only transaction detail popup with glass modal styling
struct TransactionDetailSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let transaction: Transaction
    @Environment(\.dismiss) private var dismiss

    private var emoji: String {
        let storedEmoji = vm.categories.first(where: { $0.name == transaction.category })?.emoji
        return Category.icon(for: transaction.category, storedEmoji: storedEmoji)
    }

    private var typeColor: Color {
        switch transaction.type {
        case .expense: return .red
        case .income: return Color(red: 0.2, green: 0.83, blue: 0.6)
        case .transfer: return .cyan
        }
    }

    private var sign: String {
        switch transaction.type {
        case .expense: return "−"
        case .income: return "+"
        case .transfer: return "⇄"
        }
    }

    private func formattedAccountName(_ name: String?) -> String {
        guard let name = name, !name.isEmpty else { return "—" }
        if let account = vm.accounts.first(where: { $0.name == name }),
           !account.accountNumber.isEmpty {
            let last4 = String(account.accountNumber.suffix(4))
            return "\(name) (\(last4))"
        }
        return name
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        // Amount Card
                        GlassCard(cornerRadius: 24, padding: 24) {
                            VStack(spacing: 16) {
                                // Emoji
                                Text(emoji)
                                    .font(.system(size: 48))
                                    .frame(width: 80, height: 80)
                                    .background(.ultraThinMaterial, in: Circle())

                                // Amount
                                Text("\(sign)\(CurrencyFormatter.format(transaction.amount, masked: vm.isMasked))")
                                    .font(.system(size: 32, weight: .black, design: .rounded))
                                    .foregroundColor(typeColor)
                                    .contentTransition(.numericText())

                                // Type Badge
                                Text(transaction.type.rawValue.capitalized)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                    .background(typeColor.opacity(0.8), in: Capsule())
                            }
                        }
                        .padding(.horizontal)

                        // Details Card
                        GlassCard(cornerRadius: 20, padding: 16) {
                            VStack(spacing: 14) {
                                detailRow(label: "Category", value: transaction.category)

                                if transaction.type == .transfer {
                                    detailRow(label: "From", value: formattedAccountName(transaction.fromAccount))
                                    detailRow(label: "To", value: formattedAccountName(transaction.toAccount))
                                } else {
                                    detailRow(label: "Account", value: formattedAccountName(transaction.account))
                                }

                                Divider().background(.white.opacity(0.1))

                                detailRow(label: "Date", value: transaction.date.formatted(date: .long, time: .shortened))

                                if !transaction.note.isEmpty {
                                    Divider().background(.white.opacity(0.1))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Note")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(.secondary)
                                        Text(transaction.note)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.primary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 40)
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

    @ViewBuilder
    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.primary)
        }
    }
}
