import SwiftUI

// MARK: - Add Entry View
// MARK: - Add Entry View
struct AddEntryView: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var type: TransactionType = .expense
    @State private var amount: String = ""
    @State private var selectedCategory: String = "Groceries"
    @State private var selectedAccount: String = ""
    @State private var fromAccount: String = ""
    @State private var toAccount: String = ""
    @State private var date: Date = Date()
    @State private var note: String = ""
    
    @State private var showError = false
    @State private var errorMessage = ""

    private var filteredCategories: [Category] {
        let cats: [Category]
        switch type {
        case .expense:
            cats = vm.categories.filter { $0.type == .expense || $0.type == .neutral }
        case .income:
            cats = vm.categories.filter { $0.type == .income || $0.type == .neutral }
        case .transfer:
            cats = vm.categories.filter { $0.type == .neutral }
        }
        
        // Hide system categories
        let allowed = cats.filter { !Category.systemCategories.contains($0.name) }
        
        // Custom Sort for Income
        if type == .income {
            let order = ["Salary", "Cashback", "Reversal", "Interest", "Dividend", "Redeem", "Gift", "Transfer"]
            return allowed.sorted { a, b in
                let idxA = order.firstIndex(of: a.name) ?? Int.max
                let idxB = order.firstIndex(of: b.name) ?? Int.max
                if idxA != idxB { return idxA < idxB }
                return a.name < b.name
            }
        }
        
        return allowed.sorted { $0.name < $1.name }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                HStack {
                    Text("Add Entry")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal)

                // Type Toggle
                TypeToggle(selected: $type)
                    .padding(.horizontal)
                    .onChange(of: type) { _, newVal in updateDefaults(for: newVal) }

                // Form
                GlassCard(cornerRadius: 24, padding: 20) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Amount
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Amount")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                            HStack {
                                Text("₹")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.secondary)
                                TextField("0", text: $amount)
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .keyboardType(.decimalPad)
                                    .foregroundColor(.primary)
                            }
                        }

                        Divider().background(.white.opacity(0.1))

                        // Category (not for transfer)
                        if type != .transfer {
                            customMenu(label: "Category", selection: $selectedCategory,
                                       items: filteredCategories.map(\.name), emptyLabel: "No Categories")
                        }

                        // Account fields
                        if type == .transfer {
                            customMenu(label: "From Account", selection: $fromAccount,
                                       items: vm.accounts.map(\.name), emptyLabel: "No Accounts Found")
                            customMenu(label: "To Account", selection: $toAccount,
                                       items: vm.accounts.map(\.name), emptyLabel: "No Accounts Found")
                        } else {
                            customMenu(label: "Account", selection: $selectedAccount,
                                       items: vm.accounts.map(\.name), emptyLabel: "No Accounts Found")
                        }

                        Divider().background(.white.opacity(0.1))

                        // Date
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                            .font(.system(size: 14, weight: .medium))
                            .tint(.cyan)

                        // Note
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Note")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                            TextField("Optional note", text: $note)
                                .font(.system(size: 14))
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding(.horizontal)

                // Submit
                Button { submitEntry() } label: {
                    Text("Save Entry")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            Color(white: 0.25),
                            in: RoundedRectangle(cornerRadius: 16)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                }
                .padding(.horizontal)
            }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .onAppear { prefillIfNeeded() }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    @ViewBuilder
    private func customMenu(label: String, selection: Binding<String>, items: [String], emptyLabel: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
            
            Menu {
                if items.isEmpty {
                    Text(emptyLabel)
                } else {
                    ForEach(items, id: \.self) { item in
                        Button { selection.wrappedValue = item } label: {
                            HStack {
                                Text(item)
                                if selection.wrappedValue == item { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(items.isEmpty ? emptyLabel : (selection.wrappedValue.isEmpty ? "Select" : selection.wrappedValue))
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func prefillIfNeeded() {
        // Pre-fill for Pay Now flow
        if let ruleId = vm.payingRuleId, let rule = vm.recurringRules.first(where: { $0.id == ruleId }) {
            type = rule.type
            amount = String(format: "%.0f", rule.amount)
            selectedCategory = rule.category
            selectedAccount = rule.account ?? ""
            fromAccount = rule.fromAccount ?? ""
            toAccount = rule.toAccount ?? ""
            note = rule.note
            return
        }

        // Pre-fill for CC Pay Bill flow
        if let ccAccount = vm.ccPayAccount, let ccAmount = vm.ccPayAmount {
            type = .transfer
            amount = String(format: "%.0f", ccAmount)
            selectedCategory = "Transfer"
            toAccount = ccAccount
            if let first = vm.accounts.first { fromAccount = first.name }
            return
        }

        // Default selections
        updateDefaults(for: type)
    }

    private func updateDefaults(for newType: TransactionType) {
        // Category defaults
        if newType == .expense {
             selectedCategory = vm.categories.first { ($0.type == .expense || $0.type == .neutral) && !Category.systemCategories.contains($0.name) }?.name ?? ""
        } else if newType == .income {
             selectedCategory = vm.categories.first { ($0.type == .income || $0.type == .neutral) && !Category.systemCategories.contains($0.name) }?.name ?? ""
        }
        
        // Account defaults
        if let first = vm.accounts.first {
            if selectedAccount.isEmpty { selectedAccount = first.name }
            if fromAccount.isEmpty { fromAccount = first.name }
            if toAccount.isEmpty {
                toAccount = vm.accounts.count > 1 ? vm.accounts[1].name : first.name
            }
        }
    }

    private func submitEntry() {
        guard let amt = Double(amount), amt > 0 else { return }
        
        if type == .transfer && fromAccount == toAccount {
            errorMessage = "From and To accounts cannot be the same"
            showError = true
            return
        }

        let tx = Transaction(
            type: type,
            amount: amt,
            category: type == .transfer ? "Transfer" : selectedCategory,
            account: type == .transfer ? nil : selectedAccount,
            fromAccount: type == .transfer ? fromAccount : nil,
            toAccount: type == .transfer ? toAccount : nil,
            date: date,
            note: note
        )

        vm.addTransaction(tx)

        // Reset form
        amount = ""
        note = ""
        date = Date()
        vm.selectedTab = .home
    }
}
