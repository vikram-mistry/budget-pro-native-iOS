import SwiftUI

struct RateChangeManagementCard: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var expanded = false
    @State private var showAddRate: Account? = nil
    @State private var editingChange: LoanRateChange? = nil
    @State private var editRate = ""
    @State private var editDate = Date()

    var body: some View {
        if !vm.loanAccounts.isEmpty {
            GlassCard(cornerRadius: 20, padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    // Header
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            expanded.toggle()
                        }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "percent")
                                    .font(.system(size: 12))
                                    .foregroundColor(.orange)
                                Text("Manage Loan ROI")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.primary)
                            }
                            Spacer()
                            Image(systemName: "chevron.down")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                                .rotationEffect(.degrees(expanded ? 0 : -90))
                        }
                    }

                    if expanded {
                        ForEach(vm.loanAccounts, id: \.name) { account in
                            rateSection(account)
                        }
                    }
                }
            }
            .padding(.horizontal)
            .sheet(item: $showAddRate) { account in
                AddRateChangeSheet(account: account)
                    .environmentObject(vm)
                    .presentationDetents([.fraction(0.4)])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Rate Section per Loan

    @ViewBuilder
    private func rateSection(_ account: Account) -> some View {
        let changes = vm.rateChanges(for: account.name)

        VStack(alignment: .leading, spacing: 8) {
            Divider().background(.white.opacity(0.1))

            HStack {
                Text(account.name)
                    .font(.system(size: 13, weight: .bold))
                Text("• Current: \(String(format: "%.2f", account.roi))%")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.cyan)
                Spacer()
                Button {
                    showAddRate = account
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 11))
                        Text("Add")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundColor(.cyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.cyan.opacity(0.12), in: Capsule())
                }
            }

            if changes.isEmpty {
                Text("No rate changes recorded yet")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 4)
            } else {
                ForEach(changes) { change in
                    rateChangeRow(change)
                }
            }
        }
    }

    // MARK: - Rate Change Row

    @ViewBuilder
    private func rateChangeRow(_ change: LoanRateChange) -> some View {
        let isEditing = editingChange?.id == change.id
        let df: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "dd MMM yyyy"
            return f
        }()

        if isEditing {
            // Edit mode
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    TextField("Rate (%)", text: $editRate)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .padding(8)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                        .frame(width: 100)

                    DatePicker("", selection: $editDate, displayedComponents: .date)
                        .labelsHidden()
                        .tint(.cyan)

                    Spacer()

                    Button {
                        if let rate = Double(editRate), rate > 0 {
                            change.newRate = rate
                            change.effectiveDate = editDate
                            // Update account ROI if this is the latest change
                            let allChanges = vm.rateChanges(for: change.loanAccountName)
                            if let latest = allChanges.last, latest.id == change.id {
                                if let acc = vm.accounts.first(where: { $0.name == change.loanAccountName }) {
                                    acc.roi = rate
                                }
                            }
                            vm.save()
                        }
                        editingChange = nil
                    } label: {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.mint)
                    }

                    Button {
                        editingChange = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.red.opacity(0.7))
                    }
                }
            }
            .padding(8)
            .background(Color.cyan.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        } else {
            // Display mode
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(String(format: "%.2f", change.newRate))%")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.cyan)
                    Text(df.string(from: change.effectiveDate))
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Edit button
                Button {
                    editRate = String(format: "%.2f", change.newRate)
                    editDate = change.effectiveDate
                    editingChange = change
                } label: {
                    Image(systemName: "pencil.circle")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }

                // Delete button
                Button {
                    withAnimation {
                        // If deleting latest, revert account ROI to previous
                        let allChanges = vm.rateChanges(for: change.loanAccountName)
                        if let latest = allChanges.last, latest.id == change.id {
                            let secondToLast = allChanges.dropLast().last
                            if let acc = vm.accounts.first(where: { $0.name == change.loanAccountName }) {
                                acc.roi = secondToLast?.newRate ?? acc.roi
                            }
                        }
                        vm.deleteRateChange(change)
                    }
                } label: {
                    Image(systemName: "trash.circle")
                        .font(.system(size: 16))
                        .foregroundColor(.red.opacity(0.6))
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}
