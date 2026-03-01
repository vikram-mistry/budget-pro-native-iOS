import Foundation
import SwiftData
import SwiftUI
import UIKit

@MainActor
final class AppViewModel: ObservableObject {
    // MARK: - Published State
    @Published var transactions: [Transaction] = []
    @Published var accounts: [Account] = []
    @Published var categories: [Category] = []
    @Published var recurringRules: [RecurringRule] = []
    @Published var loanRateChanges: [LoanRateChange] = []
    @Published var settings: AppSettings = AppSettings()

    @Published var isLocked: Bool = false
    @Published var isMasked: Bool = false
    @Published var selectedTab: Tab = .home

    // Pay Now flow
    @Published var payingRuleId: UUID? = nil
    @Published var ccPayAccount: String? = nil
    @Published var ccPayAmount: Double? = nil

    // Navigation Deep Links
    @Published var logFilterCategory: String? = nil
    @Published var highlightedTransactionId: UUID? = nil

    // Month Selection
    @Published var selectedMonth: Date? = nil

    func navigateToLogs(category: String? = nil, transactionId: UUID? = nil) {
        if let category { logFilterCategory = category }
        if let transactionId { highlightedTransactionId = transactionId }
        selectedTab = .logs
    }

    enum Tab: String, CaseIterable {
        case home, logs, budget, add, accounts, due, settings
        var icon: String {
            switch self {
            case .home: return "house.fill"
            case .logs: return "list.bullet"
            case .budget: return "chart.pie.fill"
            case .add: return "plus.circle.fill"
            case .accounts: return "building.columns.fill"
            case .due: return "calendar.badge.clock"
            case .settings: return "gearshape.fill"
            }
        }
        var label: String {
            switch self {
            case .home: return "Home"
            case .logs: return "Logs"
            case .budget: return "Budget"
            case .add: return "Add"
            case .accounts: return "Accounts"
            case .due: return "Due"
            case .settings: return "Settings"
            }
        }
    }

    var context: ModelContext? { modelContext }
    private var modelContext: ModelContext?

    // MARK: - Setup

    func setup(context: ModelContext) {
        self.modelContext = context
        loadData()

        if settings.faceIdEnabled {
            isLocked = true
            Task { await authenticate() }
        }

        // Schedule notifications
        Task {
            let _ = await NotificationService.requestPermission()
            NotificationService.scheduleAllReminders(rules: recurringRules, accounts: accounts)
        }

        syncWidget()
    }

    func loadData() {
        guard let ctx = modelContext else { return }
        do {
            transactions = try ctx.fetch(FetchDescriptor<Transaction>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
            accounts = try ctx.fetch(FetchDescriptor<Account>())
            categories = try ctx.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.name)]))
            recurringRules = try ctx.fetch(FetchDescriptor<RecurringRule>(sortBy: [SortDescriptor(\.dueDay)]))
            loanRateChanges = try ctx.fetch(FetchDescriptor<LoanRateChange>(sortBy: [SortDescriptor(\.effectiveDate)]))

            let settingsResults = try ctx.fetch(FetchDescriptor<AppSettings>())
            if let existing = settingsResults.first {
                settings = existing
                // Seed new categories for existing users too
                seedDefaultCategories()
            } else {
                ctx.insert(settings)
                seedDefaultCategories()
                try ctx.save()
            }

            isMasked = settings.isMasked

            // Migration: populate initialOutstandingBalance for existing loan accounts
            for account in accounts where account.type == .loan {
                if account.initialOutstandingBalance == 0 && account.outstandingBalance > 0 {
                    account.initialOutstandingBalance = account.outstandingBalance
                }
            }

            recalcBalances()
        } catch {
            print("Load error: \(error)")
        }
    }

    private func seedDefaultCategories() {
        guard let ctx = modelContext else { return }
        
        // Cache existing names to avoid O(N^2) lookups if possible, or just use categories array
        let existingNames = Set(categories.map { $0.name })
        
        for name in Category.defaultExpense {
            if !existingNames.contains(name) {
                ctx.insert(Category(name: name, type: .expense))
            }
        }
        for name in Category.defaultIncome {
            if !Category.defaultExpense.contains(name) { // "Gift" is in both
                if !existingNames.contains(name) {
                    ctx.insert(Category(name: name, type: .income))
                }
            }
        }
        for name in Category.defaultNeutral {
            if !existingNames.contains(name) {
                ctx.insert(Category(name: name, type: .neutral))
            }
        }
        for name in Category.systemCategories {
            if !existingNames.contains(name) {
                ctx.insert(Category(name: name, type: .income))
            }
        }
    }

    // MARK: - Save

    func save() {
        guard let ctx = modelContext else { return }
        do {
            try ctx.save()
            loadData()
            syncWidget()
        } catch {
            print("Save error: \(error)")
        }
    }

    // MARK: - Transactions

    func addTransaction(_ tx: Transaction) {
        guard let ctx = modelContext else { return }
        ctx.insert(tx)

        // If paying from recurring rule
        if let ruleId = payingRuleId, let rule = recurringRules.first(where: { $0.id == ruleId }) {
            tx.paidFromRuleId = ruleId
            rule.lastPaidDate = Date()
            payingRuleId = nil
        }

        // If CC Pay Bill flow
        ccPayAccount = nil
        ccPayAmount = nil

        save()
        haptic(.success)
    }

    func deleteTransaction(_ tx: Transaction) {
        modelContext?.delete(tx)
        save()
        haptic(.warning)
    }

    func updateTransaction(_ tx: Transaction) {
        save()
    }

    // MARK: - Accounts

    func addAccount(_ account: Account) {
        guard let ctx = modelContext else { return }
        ctx.insert(account)
        save()
        haptic(.success)
    }

    func deleteAccount(_ account: Account) {
        modelContext?.delete(account)
        save()
    }

    func updateAccount(_ account: Account) {
        save()
    }

    func adjustBalance(account: Account, realAmount: Double) {
        guard let ctx = modelContext else { return }
        let diff = realAmount - account.balance
        if abs(diff) > 0.01 {
            let txType: TransactionType
            if account.isCredit {
                // CC: positive diff means outstanding increased → expense; negative means decreased → income
                txType = diff > 0 ? .expense : .income
            } else {
                // Bank/Wallet: positive diff means balance increased → income; negative → expense
                txType = diff > 0 ? .income : .expense
            }
            let tx = Transaction(
                type: txType,
                amount: abs(diff),
                category: "Balance Adjustment",
                account: account.name,
                date: Date(),
                note: "Balance adjustment"
            )
            ctx.insert(tx)
        }
        save()
    }

    // MARK: - Categories

    func addCategory(_ cat: Category) {
        guard let ctx = modelContext else { return }
        ctx.insert(cat)
        save()
    }

    func deleteCategory(_ cat: Category) {
        modelContext?.delete(cat)
        save()
    }

    /// Update category and propagate name/type changes to transactions
    func updateCategory(oldName: String, category: Category) {
        if oldName != category.name {
            for tx in transactions where tx.category == oldName {
                tx.category = category.name
            }
        }
        save()
    }

    /// Update account name and propagate to transactions
    func updateAccountName(oldName: String, newName: String) {
        if oldName != newName {
            for tx in transactions {
                if tx.account == oldName { tx.account = newName }
                if tx.fromAccount == oldName { tx.fromAccount = newName }
                if tx.toAccount == oldName { tx.toAccount = newName }
            }
        }
        save()
    }

    // MARK: - Loan Backfill

    /// Generate past EMI transfer transactions from loan start to now
    /// Returns number of transactions created
    @discardableResult
    func backfillEMIPayments(loanAccount: Account, fromAccountName: String) -> Int {
        guard let ctx = modelContext,
              let startDate = loanAccount.loanStartDate,
              loanAccount.emiAmount > 0,
              let dueDay = loanAccount.emiDueDate else { return 0 }

        let cal = Calendar.current
        let now = Date()
        var count = 0

        // Start from the month AFTER loan start (first EMI month)
        var comps = cal.dateComponents([.year, .month], from: startDate)
        comps.month! += 1 // first EMI is 1 month after start
        comps.day = dueDay

        while let emiDate = cal.date(from: comps), emiDate <= now {
            // Check if a transfer to this loan already exists for this month
            let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: emiDate))!
            let monthEnd = cal.date(byAdding: .month, value: 1, to: monthStart)!

            let alreadyExists = transactions.contains { tx in
                tx.type == .transfer &&
                tx.toAccount == loanAccount.name &&
                tx.date >= monthStart && tx.date < monthEnd
            }

            if !alreadyExists {
                let tx = Transaction(
                    type: .transfer,
                    amount: loanAccount.emiAmount,
                    category: "EMI Payment",
                    fromAccount: fromAccountName,
                    toAccount: loanAccount.name,
                    date: emiDate,
                    note: "\(loanAccount.name) EMI - \(cal.component(.month, from: emiDate))/\(cal.component(.year, from: emiDate))"
                )
                ctx.insert(tx)
                count += 1
            }

            comps.month! += 1
        }

        if count > 0 {
            save()
            haptic(.success)
        }
        return count
    }

    // MARK: - Recurring Rules

    func addRule(_ rule: RecurringRule) {
        guard let ctx = modelContext else { return }
        ctx.insert(rule)
        save()
        haptic(.success)
    }

    func deleteRule(_ rule: RecurringRule) {
        modelContext?.delete(rule)
        save()
    }

    func payRule(_ rule: RecurringRule) {
        payingRuleId = rule.id

        if rule.type == .transfer {
            // Pre-fill for transfer
            ccPayAccount = rule.toAccount
            ccPayAmount = rule.amount
        }
        selectedTab = .add
    }

    func skipRule(_ rule: RecurringRule) {
        rule.lastPaidDate = Date()
        save()
        hapticImpact(.light)
    }

    func payCCBill(accountName: String, balance: Double) {
        ccPayAccount = accountName
        ccPayAmount = balance
        selectedTab = .add
    }

    // MARK: - Balance Calculation

    func recalcBalances() {
        FinancialEngine.recalcAccounts(accounts: accounts, transactions: transactions, loanRateChanges: loanRateChanges)
    }

    // MARK: - Computed Properties

    var netWorth: Double {
        FinancialEngine.netWorth(accounts: accounts)
    }

    var totalAssets: Double {
        FinancialEngine.totalAssets(accounts: accounts)
    }

    var totalLiabilities: Double {
        FinancialEngine.totalLiabilities(accounts: accounts)
    }

    var monthlyExpense: Double {
        FinancialEngine.monthlyExpense(transactions: transactions, accounts: accounts, monthStartDate: settings.monthStartDate)
    }

    var monthlyIncome: Double {
        FinancialEngine.monthlyIncome(transactions: transactions, monthStartDate: settings.monthStartDate)
    }

    var budgetRemaining: Double {
        max(0, settings.budgetMonthly - monthlyExpense)
    }

    var budgetUsedPercent: Double {
        guard settings.budgetMonthly > 0 else { return 0 }
        return (monthlyExpense / settings.budgetMonthly) * 100
    }

    var cycleDates: (start: Date, end: Date) {
        FinancialEngine.getMonthCycleDates(monthStartDate: settings.monthStartDate)
    }

    var cycleLabel: String {
        let (s, e) = cycleDates
        return "\(s.shortFormatted) – \(e.shortFormatted)"
    }

    var categorySpending: [String: Double] {
        FinancialEngine.categorySpending(transactions: transactions, accounts: accounts, monthStartDate: settings.monthStartDate)
    }

    // MARK: - Month Selection Computed Properties

    var availableMonths: [Date] {
        let cal = Calendar.current
        var monthSet = Set<DateComponents>()
        for tx in transactions {
            let comps = cal.dateComponents([.year, .month], from: tx.date)
            monthSet.insert(comps)
        }
        // Also include current month
        monthSet.insert(cal.dateComponents([.year, .month], from: Date()))
        return monthSet.compactMap { cal.date(from: $0) }.sorted(by: >)
    }

    var selectedMonthLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM-yy"
        if let month = selectedMonth {
            return formatter.string(from: month)
        }
        return formatter.string(from: Date())
    }

    var selectedCycleDates: (start: Date, end: Date) {
        if let month = selectedMonth {
            return FinancialEngine.getCycleDates(for: month, monthStartDate: settings.monthStartDate)
        }
        return cycleDates
    }

    var selectedMonthExpense: Double {
        if selectedMonth != nil {
            let (s, e) = selectedCycleDates
            return FinancialEngine.monthlyExpense(transactions: transactions, accounts: accounts, cycleStart: s, cycleEnd: e)
        }
        return monthlyExpense
    }

    var selectedMonthIncome: Double {
        if selectedMonth != nil {
            let (s, e) = selectedCycleDates
            return FinancialEngine.monthlyIncome(transactions: transactions, cycleStart: s, cycleEnd: e)
        }
        return monthlyIncome
    }

    var selectedCategorySpending: [String: Double] {
        if selectedMonth != nil {
            let (s, e) = selectedCycleDates
            return FinancialEngine.categorySpending(transactions: transactions, accounts: accounts, cycleStart: s, cycleEnd: e)
        }
        return categorySpending
    }

    var selectedDailySpendingData: [Double] {
        if selectedMonth != nil {
            let (s, e) = selectedCycleDates
            return FinancialEngine.dailySpendingData(transactions: transactions, accounts: accounts, cycleStart: s, cycleEnd: e)
        }
        return FinancialEngine.dailySpendingData(transactions: transactions, accounts: accounts, monthStartDate: settings.monthStartDate)
    }

    var selectedBudgetRemaining: Double {
        max(0, settings.budgetMonthly - selectedMonthExpense)
    }

    var selectedBudgetUsedPercent: Double {
        guard settings.budgetMonthly > 0 else { return 0 }
        return (selectedMonthExpense / settings.budgetMonthly) * 100
    }

    // MARK: - Alerts

    var dueAlerts: [(type: String, title: String, subtitle: String, rule: RecurringRule?)] {
        var alerts: [(String, String, String, RecurringRule?)] = []

        // Recurring rules
        for rule in recurringRules {
            guard !rule.isPaidThisCycle, FinancialEngine.isDueSoon(dueDay: rule.dueDay) else { continue }
            let emoji = rule.type == .income ? "✓" : "⚠️"
            alerts.append((
                "recurring",
                "\(emoji) \(rule.displayTitle) due soon",
                "Due \(rule.dueDay)\(FinancialEngine.ordinalSuffix(rule.dueDay)) • \(CurrencyFormatter.format(rule.amount))",
                rule
            ))
        }

        return alerts
    }

    var ccAlerts: [(name: String, balance: Double, dueDay: Int)] {
        accounts.compactMap { acc in
            guard acc.isCredit, acc.balance > 0, let dueDay = acc.dueDay,
                  FinancialEngine.isDueSoon(dueDay: dueDay) else { return nil }
            return (acc.name, acc.balance, dueDay)
        }
    }

    var totalAlertCount: Int { dueAlerts.count + ccAlerts.count }

    // MARK: - Widget Sync

    func syncWidget() {
        let (start, end) = cycleDates
        let label = "\(start.shortFormatted) - \(end.shortFormatted)"
        WidgetDataBridge.sync(
            expense: monthlyExpense,
            income: monthlyIncome,
            budget: settings.budgetMonthly,
            cycleLabel: label,
            hideData: settings.hideWidgetData
        )
    }

    // MARK: - Auth

    func authenticate() async {
        let success = await BiometricService.authenticate()
        if success {
            isLocked = false
            haptic(.success)
        }
    }

    // MARK: - Masking

    func toggleMasking() {
        isMasked.toggle()
        settings.isMasked = isMasked
        save()
        hapticImpact(.light)
    }

    // MARK: - Data Management

    func exportJSON() {
        guard let data = DataManager.exportJSON(
            transactions: transactions,
            accounts: accounts,
            categories: categories,
            rules: recurringRules,
            rateChanges: loanRateChanges,
            settings: settings
        ) else { return }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmm"
        let filename = "BudgetPro_\(formatter.string(from: Date())).json"
        DataManager.shareJSON(data: data, filename: filename)
    }

    func exportCSV() {
        let csv = CSVExporter.generateCSV(transactions: transactions)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        CSVExporter.share(csv: csv, filename: "BudgetPro_\(formatter.string(from: Date())).csv")
    }

    func resetAllData() {
        guard let ctx = modelContext else { return }
        transactions.forEach { ctx.delete($0) }
        accounts.forEach { ctx.delete($0) }
        categories.forEach { ctx.delete($0) }
        recurringRules.forEach { ctx.delete($0) }
        loanRateChanges.forEach { ctx.delete($0) }
        ctx.delete(settings)
        settings = AppSettings()
        ctx.insert(settings)
        seedDefaultCategories()
        save()
    }

    // MARK: - Loan Rate Changes

    var loanAccounts: [Account] {
        accounts.filter { $0.type == .loan }
    }

    func rateChanges(for accountName: String) -> [LoanRateChange] {
        loanRateChanges.filter { $0.loanAccountName == accountName }
            .sorted { $0.effectiveDate < $1.effectiveDate }
    }

    func addRateChange(_ change: LoanRateChange) {
        guard let ctx = modelContext else { return }
        ctx.insert(change)
        // Update the account's current ROI to the latest rate
        if let account = accounts.first(where: { $0.name == change.loanAccountName }) {
            account.roi = change.newRate
        }
        save()
        haptic(.success)
    }

    func deleteRateChange(_ change: LoanRateChange) {
        modelContext?.delete(change)
        save()
    }

    // MARK: - Haptics

    func haptic(_ style: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(style)
    }

    func hapticImpact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
