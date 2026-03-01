import SwiftUI

struct LogsView: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var searchText = ""
    @State private var filterType: String = "all"
    @State private var filterRange: String = "cycle"
    @State private var editingTransaction: Transaction? = nil
    @State private var viewingTransaction: Transaction? = nil
    @State private var transactionToDelete: Transaction? = nil
    @State private var showingDeleteAlert = false
    @State private var scrollOffset: CGFloat = 0

    private var filteredTransactions: [Transaction] {
        var txs = vm.transactions

        // Range filter
        switch filterRange {
        case "cycle":
            txs = txs.filter { FinancialEngine.isInCurrentCycle($0.date, monthStartDate: vm.settings.monthStartDate) }
        case "prev":
            txs = txs.filter { FinancialEngine.isInPreviousCycle($0.date, monthStartDate: vm.settings.monthStartDate) }
        default: break // "all"
        }

        // Type filter
        if filterType != "all" {
            if let type = TransactionType(rawValue: filterType) {
                txs = txs.filter { $0.type == type }
            }
        }

        // Category Filter from Navigation
        if let navCategory = vm.logFilterCategory {
            txs = txs.filter { $0.category == navCategory }
        }

        // Search
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            txs = txs.filter {
                $0.category.lowercased().contains(q) ||
                $0.note.lowercased().contains(q) ||
                ($0.account ?? "").lowercased().contains(q)
            }
        }

        return txs.sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Logs")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()

                if vm.logFilterCategory != nil {
                    Button {
                        withAnimation { vm.logFilterCategory = nil }
                    } label: {
                        Text("Clear Filter")
                            .font(.caption).bold()
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.red.opacity(0.8), in: Capsule())
                    }
                }

                Button { vm.exportCSV() } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Export Logs")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color(white: 0.25), in: Capsule())
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .headerFade(scrollOffset: scrollOffset)
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search transactions", text: $searchText)
                    .font(.system(size: 14))
            }
            .padding(10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal)
            .padding(.top, 8)

            // Filters
            HStack(spacing: 8) {
                filterPill("All", value: "all", binding: $filterType)
                filterPill("Expense", value: "expense", binding: $filterType)
                filterPill("Income", value: "income", binding: $filterType)
                filterPill("Transfer", value: "transfer", binding: $filterType)
                Spacer()
                Menu {
                    Button("This Cycle") { filterRange = "cycle" }
                    Button("Last Cycle") { filterRange = "prev" }
                    Button("All Time") { filterRange = "all" }
                } label: {
                    HStack(spacing: 3) {
                        Text(filterRange == "cycle" ? "This Cycle" : filterRange == "prev" ? "Last Cycle" : "All")
                            .font(.system(size: 11, weight: .medium))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8))
                    }
                    .foregroundColor(.cyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)

            // List
            transactionListView
        }
        .sheet(item: $viewingTransaction) { tx in
            TransactionDetailSheet(transaction: tx)
                .environmentObject(vm)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingTransaction) { tx in
            EditTransactionSheet(transaction: tx)
                .environmentObject(vm)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("Delete Transaction?", isPresented: $showingDeleteAlert, presenting: transactionToDelete) { tx in
            Button("Delete", role: .destructive) {
                vm.deleteTransaction(tx)
                transactionToDelete = nil
            }
            Button("Cancel", role: .cancel) { transactionToDelete = nil }
        } message: { tx in
            Text("Are you sure you want to delete this transaction (\(CurrencyFormatter.formatShort(tx.amount)))? This action cannot be undone.")
        }
    }

    private var transactionListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 6) {
                    ScrollOffsetDetector()
                    if filteredTransactions.isEmpty {
                        Text("No transactions found")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .padding(.top, 40)
                    } else {
                        ForEach(filteredTransactions, id: \.id) { tx in
                            TransactionRow(
                                transaction: tx,
                                isMasked: vm.isMasked,
                                onEdit: { editingTransaction = tx },
                                onDelete: {
                                    transactionToDelete = tx
                                    showingDeleteAlert = true
                                }
                            )
                                .id(tx.id)
                                .background(
                                    vm.highlightedTransactionId == tx.id
                                    ? Color.cyan.opacity(0.3).cornerRadius(16)
                                    : Color.clear.cornerRadius(16)
                                )
                                .onTapGesture {
                                    viewingTransaction = tx
                                }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 100)
                .onChange(of: vm.highlightedTransactionId) { id in
                    if let id {
                        withAnimation { proxy.scrollTo(id, anchor: .center) }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            if vm.highlightedTransactionId == id {
                                withAnimation { vm.highlightedTransactionId = nil }
                            }
                        }
                    }
                }
                .onAppear {
                    if let id = vm.highlightedTransactionId {
                         DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                             withAnimation { proxy.scrollTo(id, anchor: .center) }
                         }
                    }
                }
            }
            .coordinateSpace(name: "scroll")
            .onPreferenceChange(ScrollOffsetPreferenceKey.self) { scrollOffset = $0 }
        }
    }

    @ViewBuilder
    private func filterPill(_ label: String, value: String, binding: Binding<String>) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { binding.wrappedValue = value }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(binding.wrappedValue == value ? .white : .secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    binding.wrappedValue == value
                    ? AnyShapeStyle(LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing))
                    : AnyShapeStyle(.ultraThinMaterial)
                )
                .clipShape(Capsule())
        }
    }
}

// MARK: - Edit Transaction Sheet

struct EditTransactionSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let transaction: Transaction
    @Environment(\.dismiss) private var dismiss

    @State private var type: TransactionType
    @State private var amount: String
    @State private var category: String
    @State private var account: String
    @State private var fromAccount: String
    @State private var toAccount: String
    @State private var date: Date
    @State private var note: String
    @State private var loanPaymentType: String

    init(transaction: Transaction) {
        self.transaction = transaction
        _type = State(initialValue: transaction.type)
        _amount = State(initialValue: String(format: "%.0f", transaction.amount))
        _category = State(initialValue: transaction.category)
        _account = State(initialValue: transaction.account ?? "")
        _fromAccount = State(initialValue: transaction.fromAccount ?? "")
        _toAccount = State(initialValue: transaction.toAccount ?? "")
        _date = State(initialValue: transaction.date)
        _note = State(initialValue: transaction.note)
        _loanPaymentType = State(initialValue: transaction.category.lowercased().contains("prepay") ? "Prepayment" : "EMI Payment")
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        TypeToggle(selected: $type)
                            .padding(.horizontal)

                        GlassCard(cornerRadius: 20, padding: 16) {
                            VStack(spacing: 14) {
                                // Amount
                                HStack {
                                    Text("₹").font(.system(size: 20, weight: .bold)).foregroundColor(.secondary)
                                    TextField("0", text: $amount)
                                        .font(.system(size: 28, weight: .bold, design: .rounded))
                                        .keyboardType(.decimalPad)
                                }

                                if type != .transfer {
                                    // Filtered Categories
                                    let categories = vm.categories.filter { cat in
                                        (type == .expense ? (cat.type == .expense || cat.type == .neutral) : (cat.type == .income || cat.type == .neutral)) && !Category.systemCategories.contains(cat.name)
                                    }.map { $0.name }
                                    
                                    customMenu(label: "Category", selection: $category, items: categories, emptyLabel: "No Categories")

                                    customMenu(label: "Account", selection: $account, items: vm.accounts.map { $0.name }, emptyLabel: "No Accounts")
                                } else {
                                    customMenu(label: "From Account", selection: $fromAccount, items: vm.accounts.map { $0.name }, emptyLabel: "No Accounts")
                                    
                                    let toAccounts = vm.accounts.filter { $0.name != fromAccount }.map { $0.name }
                                    customMenu(label: "To Account", selection: $toAccount, items: toAccounts, emptyLabel: "No Accounts")

                                    // Payment type picker for loan transfers
                                    if let toAcc = vm.accounts.first(where: { $0.name == toAccount }), toAcc.type == .loan {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text("Payment Type")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(.secondary)
                                            HStack(spacing: 8) {
                                                editLoanPaymentPill("EMI Payment", icon: "calendar.badge.clock")
                                                editLoanPaymentPill("Prepayment", icon: "bolt.fill")
                                            }
                                        }
                                    }
                                }

                                DatePicker("Date", selection: $date, displayedComponents: .date)
                                    .tint(.cyan)

                                TextField("Note", text: $note)
                                    .font(.system(size: 14))
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding(.horizontal)

                        Button { saveChanges() } label: {
                            Text("Save Changes")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(white: 0.25), in: RoundedRectangle(cornerRadius: 16))
                        }
                        .padding(.horizontal)
                    }
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
            .onChange(of: type) { newType in
                if newType == .expense {
                    if let first = vm.categories.first(where: { ($0.type == .expense || $0.type == .neutral) && !Category.systemCategories.contains($0.name) }) {
                        category = first.name
                    }
                    if account.isEmpty, let firstAcc = vm.accounts.first {
                        account = firstAcc.name
                    }
                } else if newType == .income {
                    if let first = vm.categories.first(where: { ($0.type == .income || $0.type == .neutral) && !Category.systemCategories.contains($0.name) }) {
                        category = first.name
                    }
                    if account.isEmpty, let firstAcc = vm.accounts.first {
                        account = firstAcc.name
                    }
                } else if newType == .transfer {
                     if let first = vm.accounts.first {
                         if fromAccount.isEmpty { fromAccount = first.name }
                         if toAccount.isEmpty || toAccount == fromAccount {
                             toAccount = vm.accounts.count > 1 ? vm.accounts[1].name : first.name
                         }
                     }
                }
            }
            .onChange(of: fromAccount) { newFrom in
                if toAccount == newFrom {
                     if let first = vm.accounts.first(where: { $0.name != newFrom }) {
                         toAccount = first.name
                     }
                }
            }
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

    @ViewBuilder
    private func editLoanPaymentPill(_ label: String, icon: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                loanPaymentType = label
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundColor(loanPaymentType == label ? .white : .secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                loanPaymentType == label
                ? AnyShapeStyle(LinearGradient(colors: label == "Prepayment" ? [.orange, .red] : [.cyan, .mint], startPoint: .leading, endPoint: .trailing))
                : AnyShapeStyle(.ultraThinMaterial)
            )
            .clipShape(Capsule())
        }
    }

    private func saveChanges() {
        guard let amt = Double(amount), amt > 0 else { return }
        if type == .transfer {
            if fromAccount.isEmpty || toAccount.isEmpty || fromAccount == toAccount { return }
        } else {
            if account.isEmpty || category.isEmpty { return }
        }
        transaction.type = type
        transaction.amount = amt
        // For loan transfers, use the payment type as category
        if type == .transfer {
            if let toAcc = vm.accounts.first(where: { $0.name == toAccount }), toAcc.type == .loan {
                transaction.category = loanPaymentType
            } else {
                transaction.category = "Transfer"
            }
        } else {
            transaction.category = category
        }
        transaction.account = type == .transfer ? nil : account
        transaction.fromAccount = type == .transfer ? fromAccount : nil
        transaction.toAccount = type == .transfer ? toAccount : nil
        transaction.date = date
        transaction.note = note
        vm.updateTransaction(transaction)
        dismiss()
    }
}
