import SwiftUI
import SwiftData

struct DueView: View {
    @EnvironmentObject private var vm: AppViewModel
    
    // Sheets & Alerts
    @State private var showAddRule = false
    @State private var editingRule: RecurringRule? = nil
    @State private var showingDeleteAlert = false
    @State private var ruleToDelete: RecurringRule?
    @State private var scrollOffset: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            // Sticky Header
            HStack {
                Text("Due")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Button { showAddRule = true } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("Add Rule")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color(white: 0.25), in: Capsule())
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 10)
            .headerFade(scrollOffset: scrollOffset)

            ScrollView {
                VStack(spacing: 16) {
                    ScrollOffsetDetector()

                // CC Bills Due
                ForEach(vm.ccAlerts, id: \.name) { alert in
                    GlassCard(cornerRadius: 20, padding: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text("💳")
                                    Text(alert.name)
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                Text("Outstanding: \(CurrencyFormatter.format(alert.balance, masked: vm.isMasked))")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                Text("Due: \(alert.dueDay)\(FinancialEngine.ordinalSuffix(alert.dueDay))")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button {
                                vm.payCCBill(accountName: alert.name, balance: alert.balance)
                            } label: {
                                Text("Pay Bill")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(LinearGradient(colors: [.cyan, .indigo], startPoint: .leading, endPoint: .trailing), in: Capsule())
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Recurring Rules
                if vm.recurringRules.isEmpty && vm.ccAlerts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "bell.slash")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary.opacity(0.3))
                        Text("No recurring rules yet")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 60)
                }

                ForEach(vm.recurringRules, id: \.id) { rule in
                    ruleCard(rule)
                        .padding(.horizontal)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .coordinateSpace(name: "scroll")
        .onPreferenceChange(ScrollOffsetPreferenceKey.self) { scrollOffset = $0 }
        .sheet(isPresented: $showAddRule) {
            RecurringRuleSheet(rule: nil)
                .environmentObject(vm)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingRule) { rule in
            RecurringRuleSheet(rule: rule)
                .environmentObject(vm)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .alert("Delete Rule?", isPresented: $showingDeleteAlert, presenting: ruleToDelete) { rule in
            Button("Delete", role: .destructive) {
                vm.deleteRule(rule)
                ruleToDelete = nil
            }
            Button("Cancel", role: .cancel) {
                ruleToDelete = nil
            }
        } message: { rule in
            Text("Are you sure you want to delete '\(rule.displayTitle)'? This cannot be undone.")
        }
    }
}

    @ViewBuilder
    private func ruleCard(_ rule: RecurringRule) -> some View {
        GlassCard(cornerRadius: 20, padding: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(rule.displayTitle)
                            .font(.system(size: 14, weight: .semibold))
                        statusBadge(rule)
                    }
                    HStack(spacing: 8) {
                        Text(CurrencyFormatter.format(rule.amount, masked: vm.isMasked))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                        Text("•")
                            .foregroundColor(.secondary)
                        Text("Due \(rule.dueDay)\(FinancialEngine.ordinalSuffix(rule.dueDay))")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        
                        Text(rule.frequency.capitalized)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.cyan.opacity(0.15), in: Capsule())
                    }
                }
                Spacer()

                if rule.isPaidThisCycle {
                    Text("Paid ✓")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.mint)
                } else {
                    VStack(spacing: 6) {
                        Button {
                            vm.payRule(rule)
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        } label: {
                            Text("Pay")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing), in: Capsule())
                        }
                        Button {
                            vm.skipRule(rule)
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        } label: {
                            Text("Skip")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                    }
                }

                // Inline action buttons
                VStack(spacing: 12) {
                    Button { editingRule = rule } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 14))
                            .foregroundColor(.cyan)
                    }
                    Button {
                        ruleToDelete = rule
                        showingDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 14))
                            .foregroundColor(.red)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func statusBadge(_ rule: RecurringRule) -> some View {
        if rule.isPaidThisCycle {
            Text("✓")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white)
                .padding(4)
                .background(.mint, in: Circle())
        } else if FinancialEngine.isDueSoon(dueDay: rule.dueDay) {
            Text("!")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white)
                .padding(4)
                .background(.orange, in: Circle())
        }
    }
}

// MARK: - Recurring Rule Sheet
struct RecurringRuleSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let rule: RecurringRule?
    @Environment(\.dismiss) private var dismiss

    @State private var type: TransactionType = .expense
    @State private var amount = ""
    @State private var category = ""
    @State private var account = ""
    @State private var fromAccount = ""
    @State private var toAccount = ""
    @State private var note = ""
    @State private var dueDay = ""
    @State private var frequency = "monthly"
    
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Type Selection
                        VStack(alignment: .leading, spacing: 8) {
                            Text("TYPE")
                                .font(.caption).bold()
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                            TypeToggle(selected: $type)
                                .padding(.horizontal)
                        }
                        .onChange(of: type) { _, newType in updateDefaults(for: newType) }

                        // Amount & Category
                        GlassCard(cornerRadius: 20, padding: 16) {
                            VStack(alignment: .leading, spacing: 16) {
                                // Amount
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("AMOUNT")
                                        .font(.caption).bold()
                                        .foregroundColor(.secondary)
                                    HStack {
                                        Text("₹").font(.system(size: 20, weight: .bold)).foregroundColor(.secondary)
                                        TextField("0", text: $amount)
                                            .font(.system(size: 24, weight: .bold, design: .rounded))
                                            .keyboardType(.decimalPad)
                                    }
                                }

                                Divider().background(.white.opacity(0.1))

                                if type != .transfer {
                                    // Category
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("CATEGORY")
                                            .font(.caption).bold()
                                            .foregroundColor(.secondary)
                                        
                                        let cats = vm.categories.filter { cat in
                                            (type == .expense ? (cat.type == .expense || cat.type == .neutral) : (cat.type == .income || cat.type == .neutral)) && !Category.systemCategories.contains(cat.name)
                                        }
                                        
                                        Menu {
                                            ForEach(cats, id: \.name) { cat in
                                                Button { category = cat.name } label: {
                                                    HStack {
                                                        Text(cat.name)
                                                        if category == cat.name { Image(systemName: "checkmark") }
                                                    }
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                Text(category.isEmpty ? "Select Category" : category)
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                Image(systemName: "chevron.up.chevron.down")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            .padding(10)
                                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                        }
                                    }

                                    Divider().background(.white.opacity(0.1))

                                    // Linked Account
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("LINKED ACCOUNT")
                                            .font(.caption).bold()
                                            .foregroundColor(.secondary)
                                        
                                        Menu {
                                            if vm.accounts.isEmpty {
                                                Text("No Accounts Found")
                                            } else {
                                                ForEach(vm.accounts, id: \.name) { acc in
                                                    Button { account = acc.name } label: {
                                                        HStack {
                                                            Text(acc.name)
                                                            if account == acc.name { Image(systemName: "checkmark") }
                                                        }
                                                    }
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                Text(vm.accounts.isEmpty ? "No Accounts Found" : (account.isEmpty ? "Select Account" : account))
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                Image(systemName: "chevron.up.chevron.down")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            .padding(10)
                                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                        }
                                    }
                                } else {
                                    // Transfer: From -> To
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("FROM ACCOUNT")
                                            .font(.caption).bold()
                                            .foregroundColor(.secondary)
                                        
                                        Menu {
                                            if vm.accounts.isEmpty {
                                                Text("No Accounts Found")
                                            } else {
                                                ForEach(vm.accounts, id: \.name) { acc in
                                                    Button { fromAccount = acc.name } label: {
                                                        HStack {
                                                            Text(acc.name)
                                                            if fromAccount == acc.name { Image(systemName: "checkmark") }
                                                        }
                                                    }
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                Text(vm.accounts.isEmpty ? "No Accounts Found" : (fromAccount.isEmpty ? "Select" : fromAccount))
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                Image(systemName: "chevron.up.chevron.down")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            .padding(10)
                                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                        }
                                    }

                                    Divider().background(.white.opacity(0.1))

                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("TO ACCOUNT")
                                            .font(.caption).bold()
                                            .foregroundColor(.secondary)
                                        
                                        Menu {
                                            if vm.accounts.isEmpty {
                                                Text("No Accounts Found")
                                            } else {
                                                ForEach(vm.accounts, id: \.name) { acc in
                                                    Button { toAccount = acc.name } label: {
                                                        HStack {
                                                            Text(acc.name)
                                                            if toAccount == acc.name { Image(systemName: "checkmark") }
                                                        }
                                                    }
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                Text(vm.accounts.isEmpty ? "No Accounts Found" : (toAccount.isEmpty ? "Select" : toAccount))
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                Image(systemName: "chevron.up.chevron.down")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            .padding(10)
                                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)

                        // Schedule Details (Due Day & Frequency)
                        GlassCard(cornerRadius: 20, padding: 16) {
                            VStack(alignment: .leading, spacing: 16) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("DUE DAY")
                                        .font(.caption).bold()
                                        .foregroundColor(.secondary)
                                    TextField("Day (1-31)", text: $dueDay)
                                        .keyboardType(.numberPad)
                                        .padding(10)
                                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                }

                                Divider().background(.white.opacity(0.1))

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("FREQUENCY")
                                        .font(.caption).bold()
                                        .foregroundColor(.secondary)
                                    Picker("Frequency", selection: $frequency) {
                                        Text("Monthly").tag("monthly")
                                        Text("Weekly").tag("weekly")
                                        Text("Yearly").tag("yearly")
                                    }
                                    .pickerStyle(.segmented)
                                }
                            }
                        }
                        .padding(.horizontal)

                        // Note
                        GlassCard(cornerRadius: 20, padding: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("NOTE")
                                    .font(.caption).bold()
                                    .foregroundColor(.secondary)
                                TextField("Optional purposes", text: $note)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .padding(.horizontal)
                        
                        // Save Button
                        Button { saveRule() } label: {
                            Text(rule == nil ? "Add Rule" : "Save Changes")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(white: 0.25), in: RoundedRectangle(cornerRadius: 16))
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 20)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle(rule == nil ? "New Rule" : "Edit Rule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
        .onAppear { populateFields() }
    }

    private func populateFields() {
        if let rule = rule {
            type = rule.type
            amount = String(format: "%.0f", rule.amount)
            category = rule.category
            account = rule.account ?? ""
            fromAccount = rule.fromAccount ?? ""
            toAccount = rule.toAccount ?? ""
            note = rule.note
            dueDay = "\(rule.dueDay)"
            frequency = rule.frequency
        } else {
            // Defaults for new rule
            updateDefaults(for: type)
        }
    }

    private func updateDefaults(for newType: TransactionType) {
        // Category Default
        if newType == .expense {
             if let first = vm.categories.first(where: { ($0.type == .expense || $0.type == .neutral) && !Category.systemCategories.contains($0.name) }) {
                 category = first.name
             }
        } else if newType == .income {
             if let first = vm.categories.first(where: { ($0.type == .income || $0.type == .neutral) && !Category.systemCategories.contains($0.name) }) {
                 category = first.name
             }
        }
        
        // Account Default
        if let first = vm.accounts.first {
            if account.isEmpty && newType != .transfer { account = first.name }
            if fromAccount.isEmpty { fromAccount = first.name }
            if toAccount.isEmpty {
                toAccount = vm.accounts.count > 1 ? vm.accounts[1].name : first.name
            }
        }
    }

    private func saveRule() {
        guard let amt = Double(amount), amt > 0 else {
            errorMessage = "Please enter a valid amount"
            showError = true
            return
        }
        let day = Int(dueDay) ?? 1
        
        if type == .transfer && fromAccount == toAccount {
            errorMessage = "From and To accounts cannot be the same"
            showError = true
            return
        }

        let accName: String? = account.isEmpty ? nil : account

        if let existing = rule {
            existing.type = type
            existing.amount = amt
            existing.category = type == .transfer ? "Transfer" : category
            existing.account = type == .transfer ? nil : accName
            existing.fromAccount = type == .transfer ? fromAccount : nil
            existing.toAccount = type == .transfer ? toAccount : nil
            existing.note = note
            existing.dueDay = day
            existing.frequency = frequency
            vm.save()
        } else {
            let newRule = RecurringRule(
                type: type, amount: amt,
                category: type == .transfer ? "Transfer" : category,
                account: type == .transfer ? nil : accName,
                fromAccount: type == .transfer ? fromAccount : nil,
                toAccount: type == .transfer ? toAccount : nil,
                note: note, dueDay: day, frequency: frequency
            )
            vm.addRule(newRule)
        }
        dismiss()
    }
}
