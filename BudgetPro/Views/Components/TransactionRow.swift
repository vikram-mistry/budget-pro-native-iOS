import SwiftUI

/// Reusable transaction row matching the web app's glassmorphism style
struct TransactionRow: View {
    let transaction: Transaction
    var showRunningBalance: Bool = false
    var runningBalance: Double? = nil
    var isMasked: Bool = false
    var onEdit: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var vm: AppViewModel

    private func formattedAccountName(_ name: String?) -> String {
        guard let name = name, !name.isEmpty else { return "" }
        if let account = vm.accounts.first(where: { $0.name == name }),
           !account.accountNumber.isEmpty {
            let last4 = String(account.accountNumber.suffix(4))
            return "\(name) (\(last4))"
        }
        return name
    }

    private var emoji: String {
        let storedEmoji = vm.categories.first(where: { $0.name == transaction.category })?.emoji
        return Category.icon(for: transaction.category, storedEmoji: storedEmoji)
    }

    private var amountColor: Color {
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

    var body: some View {
        HStack(spacing: 12) {
            // Emoji circle
            Text(emoji)
                .font(.title3)
                .frame(width: 40, height: 40)
                .background(.ultraThinMaterial, in: Circle())

            // Details
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.note.isEmpty ? transaction.category : transaction.note)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    if !transaction.note.isEmpty {
                        Text(transaction.category)
                        Text("•")
                    }

                    if transaction.type == .transfer {
                        Text("\(formattedAccountName(transaction.fromAccount)) → \(formattedAccountName(transaction.toAccount))")
                    } else {
                        Text(formattedAccountName(transaction.account))
                    }
                }
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(sign)\(CurrencyFormatter.format(transaction.amount, masked: isMasked))")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(amountColor)

                Text(transaction.date.recordFormatted)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)

                if showRunningBalance, let bal = runningBalance {
                    Text(CurrencyFormatter.formatShort(bal))
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(.ultraThinMaterial, in: Capsule())
                }
            }
            // Inline actions
            if onEdit != nil || onDelete != nil {
                VStack(spacing: 12) {
                    if let onEdit {
                        Button(action: onEdit) {
                            Image(systemName: "pencil")
                                .font(.system(size: 14))
                                .foregroundColor(.cyan)
                        }
                    }
                    if let onDelete {
                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                        }
                    }
                }
                .padding(.leading, 8)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Currency text view with masking support
struct AmountText: View {
    let amount: Double
    var isMasked: Bool = false
    var style: Font = .title2
    var weight: Font.Weight = .bold
    var color: Color = .primary

    var body: some View {
        Text(CurrencyFormatter.format(amount, masked: isMasked))
            .font(style.weight(weight))
            .foregroundColor(color)
            .contentTransition(.numericText())
    }
}

/// Expense/Income/Transfer segmented toggle
struct TypeToggle: View {
    @Binding var selected: TransactionType

    var body: some View {
        Picker("Type", selection: $selected) {
            ForEach(TransactionType.allCases, id: \.self) { type in
                Text(type.rawValue.capitalized).tag(type)
            }
        }
        .pickerStyle(.segmented)
    }
}
