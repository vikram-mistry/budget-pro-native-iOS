import SwiftUI

struct AccountsView: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var showAddSheet = false
    @State private var editingAccount: Account? = nil
    @State private var adjustingAccount: Account? = nil
    @State private var accountToDelete: Account? = nil
    @State private var showingDeleteAlert = false
    @State private var loanInfoAccount: Account? = nil
    @State private var scrollOffset: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            // Sticky Header
            VStack(spacing: 16) {
                // Title & Add Button
                HStack {
                    Text("Accounts")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    Button { showAddSheet = true } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                            Text("Add")
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color(white: 0.25), in: Capsule())
                    }
                }
                .padding(.horizontal)

                // Net Worth Summary (Fixed)
                GlassCard(cornerRadius: 20, padding: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Net Worth")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                            AmountText(amount: vm.netWorth, isMasked: vm.isMasked,
                                       style: .title2, color: vm.netWorth >= 0 ? .mint : .red)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 8) {
                            HStack(spacing: 4) {
                                Circle().fill(.mint).frame(width: 6, height: 6)
                                Text("Assets: \(CurrencyFormatter.format(vm.totalAssets, masked: vm.isMasked))")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            HStack(spacing: 4) {
                                Circle().fill(.red).frame(width: 6, height: 6)
                                Text("Debts: \(CurrencyFormatter.format(vm.totalLiabilities, masked: vm.isMasked))")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 16)
            .headerFade(scrollOffset: scrollOffset)

            ScrollView {
                VStack(spacing: 16) {
                    ScrollOffsetDetector()
                // Account Cards
                ForEach(vm.accounts, id: \.name) { account in
                    accountCard(account)
                        .padding(.horizontal)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .coordinateSpace(name: "scroll")
        .onPreferenceChange(ScrollOffsetPreferenceKey.self) { scrollOffset = $0 }
        .sheet(isPresented: $showAddSheet) {
            AddAccountSheet()
                .environmentObject(vm)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingAccount) { acc in
            EditAccountSheet(account: acc)
                .environmentObject(vm)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $adjustingAccount) { acc in
            AdjustBalanceSheet(account: acc)
                .environmentObject(vm)
                .presentationDetents([.fraction(0.4)])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $loanInfoAccount) { acc in
            LoanInfoSheet(account: acc)
                .environmentObject(vm)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .alert("Delete Account?", isPresented: $showingDeleteAlert, presenting: accountToDelete) { acc in
            Button("Delete", role: .destructive) {
                vm.deleteAccount(acc)
                accountToDelete = nil
            }
            Button("Cancel", role: .cancel) { accountToDelete = nil }
        } message: { acc in
            Text("Are you sure you want to delete '\(acc.name)'? All associated transactions will also be permanently deleted.")
        }
    }
}

    @ViewBuilder
    private func accountCard(_ account: Account) -> some View {
        GlassCard(cornerRadius: 20, padding: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(account.name)
                            .font(.system(size: 15, weight: .semibold))
                        Text(account.type.displayName)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                    if !account.accountNumber.isEmpty {
                        Text(account.accountNumber)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    if account.isCredit, let dueDay = account.dueDay {
                        Text("Due: \(dueDay)\(FinancialEngine.ordinalSuffix(dueDay))")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    if account.type == .loan {
                        // Loan: Show outstanding balance
                        AmountText(
                            amount: account.outstandingBalance,
                            isMasked: vm.isMasked,
                            style: .body,
                            weight: .bold,
                            color: account.outstandingBalance > 0 ? .red : .mint
                        )
                        if account.outstandingBalance > 0 {
                            Text("Outstanding")
                                .font(.system(size: 9))
                                .foregroundColor(.red.opacity(0.7))
                        }
                    } else {
                        AmountText(
                            amount: account.balance,
                            isMasked: vm.isMasked,
                            style: .body,
                            weight: .bold,
                            color: account.isCredit
                                ? (account.balance > 0 ? .red : .mint)
                                : (account.balance >= 0 ? .primary : .red)
                        )
                        if account.isCredit && account.balance > 0 {
                            Text("Outstanding")
                                .font(.system(size: 9))
                                .foregroundColor(.red.opacity(0.7))
                        }
                    }
                    // Inline action buttons
                    HStack(spacing: 16) {
                        if account.type == .loan {
                            Button { loanInfoAccount = account } label: {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 14))
                                    .foregroundColor(.mint)
                            }
                        }
                        Button { editingAccount = account } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 14))
                                .foregroundColor(.cyan)
                        }
                        if account.type != .loan {
                            Button { adjustingAccount = account } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 14))
                                    .foregroundColor(.orange)
                            }
                        }
                        Button {
                            accountToDelete = account
                            showingDeleteAlert = true
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
    }
}

// MARK: - Loan Info Sheet
struct LoanInfoSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let account: Account
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                VStack(spacing: 16) {
                    GlassCard(cornerRadius: 20, padding: 20) {
                        VStack(spacing: 16) {
                            HStack {
                                Text(account.name)
                                    .font(.system(size: 18, weight: .bold))
                                Spacer()
                                Text("Loan")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(.ultraThinMaterial, in: Capsule())
                            }

                            Divider().background(.white.opacity(0.1))

                            infoRow(label: "Outstanding Balance", value: CurrencyFormatter.format(account.outstandingBalance, masked: vm.isMasked))
                            infoRow(label: "Rate of Interest", value: "\(String(format: "%.2f", account.roi))%")
                            infoRow(label: "Tenure Remaining", value: "\(account.tenureRemaining) months")
                            if let emiDay = account.emiDueDate {
                                infoRow(label: "EMI Due Date", value: "\(emiDay)\(FinancialEngine.ordinalSuffix(emiDay)) of month")
                            }
                            if !account.accountNumber.isEmpty {
                                infoRow(label: "Account Number", value: account.accountNumber)
                            }
                        }
                    }
                    .padding(.horizontal)
                    Spacer()
                }
                .padding(.top, 20)
            }
            .navigationTitle("Loan Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
    }

    @ViewBuilder
    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
        }
    }
}

// MARK: - Add Account Sheet
struct AddAccountSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var accountNumber = ""
    @State private var type: AccountType = .bank
    @State private var dueDay = ""
    @State private var initialBalance = ""
    // Loan fields
    @State private var roi = ""
    @State private var outstandingBalance = ""
    @State private var emiDueDate = ""
    @State private var tenureRemaining = ""
    @State private var loanStartDate = Date()
    @State private var emiAmount = ""
    @State private var linkedAccount = ""

    private var bankAccounts: [Account] {
        vm.accounts.filter { $0.type == .bank || $0.type == .wallet }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                ScrollView {
                VStack(spacing: 16) {
                    GlassCard(cornerRadius: 20, padding: 16) {
                        VStack(spacing: 14) {
                            TextField("Account Name", text: $name)
                                .font(.system(size: 16, weight: .medium))
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                            TextField("Account Number (Optional)", text: $accountNumber)
                                .font(.system(size: 16, weight: .medium))
                                .keyboardType(.numberPad)
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                            VStack(alignment: .leading, spacing: 6) {
                                Text("ACCOUNT TYPE")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Menu {
                                    ForEach(AccountType.allCases, id: \.self) { t in
                                        Button { type = t } label: {
                                            HStack {
                                                Text(t.displayName)
                                                if type == t { Image(systemName: "checkmark") }
                                            }
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(type.displayName)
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

                            if type == .credit {
                                TextField("Due Day (1-31)", text: $dueDay)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }

                            if type == .loan {
                                Divider().background(.white.opacity(0.1))
                                Text("LOAN DETAILS")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                TextField("Rate of Interest (%)", text: $roi)
                                    .keyboardType(.decimalPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                TextField("Outstanding Balance", text: $outstandingBalance)
                                    .keyboardType(.decimalPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                TextField("EMI Amount", text: $emiAmount)
                                    .keyboardType(.decimalPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                DatePicker("Loan Start Date", selection: $loanStartDate, displayedComponents: .date)
                                    .font(.system(size: 14))
                                    .tint(.cyan)

                                TextField("EMI Due Date (1-31)", text: $emiDueDate)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                TextField("Total Tenure (months)", text: $tenureRemaining)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                // Linked Bank Account for EMI auto-debit
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("LINKED BANK ACCOUNT")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.secondary)
                                    Menu {
                                        Button { linkedAccount = "" } label: {
                                            HStack {
                                                Text("None")
                                                if linkedAccount.isEmpty { Image(systemName: "checkmark") }
                                            }
                                        }
                                        ForEach(bankAccounts, id: \.name) { acc in
                                            Button { linkedAccount = acc.name } label: {
                                                HStack {
                                                    Text(acc.name)
                                                    if linkedAccount == acc.name { Image(systemName: "checkmark") }
                                                }
                                            }
                                        }
                                    } label: {
                                        HStack {
                                            Text(linkedAccount.isEmpty ? "Select Account" : linkedAccount)
                                                .foregroundColor(linkedAccount.isEmpty ? .secondary : .primary)
                                            Spacer()
                                            Image(systemName: "chevron.up.chevron.down")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(10)
                                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                                    }
                                    Text("Auto-creates monthly EMI recurring rule")
                                        .font(.system(size: 9))
                                        .foregroundColor(.secondary.opacity(0.6))
                                }
                            }

                            if type != .loan {
                                TextField("Initial Balance", text: $initialBalance)
                                    .keyboardType(.decimalPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    .padding(.horizontal)

                    Button { addAccount() } label: {
                        Text("Add Account")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(white: 0.25), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal)

                    Spacer()
                }
                .padding(.top, 20)
                }
            }
            .navigationTitle("Add Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
    }

    private func addAccount() {
        guard !name.isEmpty else { return }
        let bal = Double(initialBalance) ?? 0
        let account = Account(
            name: name, type: type,
            dueDay: type == .credit ? Int(dueDay) : nil,
            balance: type == .loan ? 0 : bal,
            initialBalance: type == .loan ? 0 : bal,
            accountNumber: accountNumber,
            roi: Double(roi) ?? 0,
            outstandingBalance: Double(outstandingBalance) ?? 0,
            initialOutstandingBalance: Double(outstandingBalance) ?? 0,
            emiDueDate: type == .loan ? Int(emiDueDate) : nil,
            tenureRemaining: Int(tenureRemaining) ?? 0,
            loanStartDate: type == .loan ? loanStartDate : nil,
            emiAmount: Double(emiAmount) ?? 0
        )
        vm.addAccount(account)

        // Auto-create recurring EMI transfer rule if linked account is set
        if type == .loan, !linkedAccount.isEmpty,
           let emiAmt = Double(emiAmount), emiAmt > 0,
           let dueDay = Int(emiDueDate), dueDay > 0 {
            let rule = RecurringRule(
                type: .transfer,
                amount: emiAmt,
                category: "EMI Payment",
                fromAccount: linkedAccount,
                toAccount: name,
                note: "\(name) EMI",
                dueDay: dueDay,
                frequency: "monthly"
            )
            vm.addRule(rule)
        }

        dismiss()
    }
}

// MARK: - Edit Account Sheet
struct EditAccountSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let account: Account
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var accountNumber: String
    @State private var type: AccountType
    @State private var dueDay: String
    // Loan fields
    @State private var roi: String
    @State private var outstandingBalance: String
    @State private var emiDueDate: String
    @State private var tenureRemaining: String
    @State private var loanStartDate: Date
    @State private var emiAmount: String

    init(account: Account) {
        self.account = account
        _name = State(initialValue: account.name)
        _accountNumber = State(initialValue: account.accountNumber)
        _type = State(initialValue: account.type)
        _dueDay = State(initialValue: account.dueDay.map(String.init) ?? "")
        _roi = State(initialValue: account.roi > 0 ? String(format: "%.2f", account.roi) : "")
        _outstandingBalance = State(initialValue: account.outstandingBalance > 0 ? String(format: "%.0f", account.outstandingBalance) : "")
        _emiDueDate = State(initialValue: account.emiDueDate.map(String.init) ?? "")
        _tenureRemaining = State(initialValue: account.tenureRemaining > 0 ? String(account.tenureRemaining) : "")
        _loanStartDate = State(initialValue: account.loanStartDate ?? Date())
        _emiAmount = State(initialValue: account.emiAmount > 0 ? String(format: "%.0f", account.emiAmount) : "")
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                ScrollView {
                VStack(spacing: 16) {
                    GlassCard(cornerRadius: 20, padding: 16) {
                        VStack(spacing: 14) {
                            TextField("Account Name", text: $name)
                                .font(.system(size: 16, weight: .medium))
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                            TextField("Account Number (Optional)", text: $accountNumber)
                                .font(.system(size: 16, weight: .medium))
                                .keyboardType(.numberPad)
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                            VStack(alignment: .leading, spacing: 6) {
                                Text("ACCOUNT TYPE")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Menu {
                                    ForEach(AccountType.allCases, id: \.self) { t in
                                        Button { type = t } label: {
                                            HStack {
                                                Text(t.displayName)
                                                if type == t { Image(systemName: "checkmark") }
                                            }
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(type.displayName)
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

                            if type == .credit {
                                TextField("Due Day", text: $dueDay)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }

                            if type == .loan {
                                Divider().background(.white.opacity(0.1))
                                Text("LOAN DETAILS")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                TextField("Rate of Interest (%)", text: $roi)
                                    .keyboardType(.decimalPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                TextField("Outstanding Balance", text: $outstandingBalance)
                                    .keyboardType(.decimalPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                TextField("EMI Amount", text: $emiAmount)
                                    .keyboardType(.decimalPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                DatePicker("Loan Start Date", selection: $loanStartDate, displayedComponents: .date)
                                    .font(.system(size: 14))
                                    .tint(.cyan)

                                TextField("EMI Due Date (1-31)", text: $emiDueDate)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                                TextField("Total Tenure (months)", text: $tenureRemaining)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    .padding(.horizontal)

                    Button {
                        saveAccount()
                    } label: {
                        Text("Save")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(white: 0.25), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal)

                    Spacer()
                }
                .padding(.top, 20)
                }
            }
            .navigationTitle("Edit Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
    }

    private func saveAccount() {
        let oldName = account.name
        account.name = name
        account.accountNumber = accountNumber
        account.type = type
        account.dueDay = type == .credit ? Int(dueDay) : nil
        // Loan fields
        account.roi = Double(roi) ?? 0
        let newOutstanding = Double(outstandingBalance) ?? 0
        account.outstandingBalance = newOutstanding
        account.initialOutstandingBalance = newOutstanding
        account.emiDueDate = type == .loan ? Int(emiDueDate) : nil
        account.tenureRemaining = Int(tenureRemaining) ?? 0
        account.loanStartDate = type == .loan ? loanStartDate : nil
        account.emiAmount = Double(emiAmount) ?? 0
        // Propagate name change to transactions
        vm.updateAccountName(oldName: oldName, newName: name)
        dismiss()
    }
}

// MARK: - Adjust Balance Sheet
struct AdjustBalanceSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let account: Account
    @Environment(\.dismiss) private var dismiss
    @State private var realAmount = ""

    private var diff: Double? {
        guard let real = Double(realAmount) else { return nil }
        return real - account.balance
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                VStack(spacing: 16) {
                    GlassCard(cornerRadius: 20, padding: 16) {
                        VStack(spacing: 14) {
                            HStack {
                                Text("Current Balance:")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(CurrencyFormatter.format(account.balance))
                                    .font(.system(size: 15, weight: .bold))
                            }

                            TextField(account.isCredit ? "Actual Outstanding" : "Actual Balance", text: $realAmount)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                            if let d = diff {
                                HStack {
                                    Text("Adjustment:")
                                        .font(.system(size: 12)).foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(d >= 0 ? "+" : "")\(CurrencyFormatter.format(d))")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(d >= 0 ? .mint : .red)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)

                    Button {
                        guard let real = Double(realAmount) else { return }
                        vm.adjustBalance(account: account, realAmount: real)
                        dismiss()
                    } label: {
                        Text("Adjust")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(white: 0.25), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal)

                    Spacer()
                }
                .padding(.top, 20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
    }
}

extension Account: Identifiable {
    public var id: String { name }
}

