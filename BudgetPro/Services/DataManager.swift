import Foundation
import SwiftData
import UIKit

/// Handles JSON import/export and data reset
final class DataManager {

    // MARK: - Export

    struct ExportData: Codable {
        var transactions: [TransactionDTO]
        var accounts: [AccountDTO]
        var categories: [CategoryDTO]
        var recurringRules: [RecurringRuleDTO]
        var loanRateChanges: [LoanRateChangeDTO]?
        var budgetMonthly: Double
        var monthStartDate: Int
        var faceIdEnabled: Bool
        var hideWidgetData: Bool
    }

    struct TransactionDTO: Codable {
        var id: String
        var type: String
        var amount: Double
        var category: String
        var account: String?
        var fromAccount: String?
        var toAccount: String?
        var date: String
        var note: String
        var paidFromRuleId: String?
        var createdAt: String
    }

    struct AccountDTO: Codable {
        var name: String
        var type: String
        var dueDay: Int?
        var initialBalance: Double
        var accountNumber: String?
        // Loan fields
        var roi: Double?
        var outstandingBalance: Double?
        var initialOutstandingBalance: Double?
        var emiDueDate: Int?
        var tenureRemaining: Int?
        var loanStartDate: String?
        var emiAmount: Double?
    }

    struct CategoryDTO: Codable {
        var name: String
        var type: String
        var budget: Double
        var emoji: String?
    }

    struct RecurringRuleDTO: Codable {
        var id: String
        var type: String
        var amount: Double
        var category: String
        var account: String?
        var fromAccount: String?
        var toAccount: String?
        var note: String
        var dueDay: Int
        var frequency: String
        var lastPaidDate: String?
        var createdAt: String
    }

    struct LoanRateChangeDTO: Codable {
        var id: String
        var loanAccountName: String
        var effectiveDate: String
        var newRate: Double
        var createdAt: String
    }

    static func exportJSON(
        transactions: [Transaction],
        accounts: [Account],
        categories: [Category],
        rules: [RecurringRule],
        rateChanges: [LoanRateChange] = [],
        settings: AppSettings
    ) -> Data? {
        let df = ISO8601DateFormatter()

        let data = ExportData(
            transactions: transactions.map {
                TransactionDTO(
                    id: $0.id.uuidString, type: $0.type.rawValue, amount: $0.amount,
                    category: $0.category, account: $0.account,
                    fromAccount: $0.fromAccount, toAccount: $0.toAccount,
                    date: df.string(from: $0.date), note: $0.note,
                    paidFromRuleId: $0.paidFromRuleId?.uuidString,
                    createdAt: df.string(from: $0.createdAt)
                )
            },
            accounts: accounts.map {
                AccountDTO(name: $0.name, type: $0.type.rawValue, dueDay: $0.dueDay, initialBalance: $0.initialBalance, accountNumber: $0.accountNumber.isEmpty ? nil : $0.accountNumber, roi: $0.roi > 0 ? $0.roi : nil, outstandingBalance: $0.outstandingBalance > 0 ? $0.outstandingBalance : nil, initialOutstandingBalance: $0.initialOutstandingBalance > 0 ? $0.initialOutstandingBalance : nil, emiDueDate: $0.emiDueDate, tenureRemaining: $0.tenureRemaining > 0 ? $0.tenureRemaining : nil, loanStartDate: $0.loanStartDate.map { df.string(from: $0) }, emiAmount: $0.emiAmount > 0 ? $0.emiAmount : nil)
            },
            categories: categories.map {
                CategoryDTO(name: $0.name, type: $0.type.rawValue, budget: $0.budget, emoji: $0.emoji)
            },
            recurringRules: rules.map {
                RecurringRuleDTO(
                    id: $0.id.uuidString, type: $0.type.rawValue, amount: $0.amount,
                    category: $0.category, account: $0.account,
                    fromAccount: $0.fromAccount, toAccount: $0.toAccount,
                    note: $0.note, dueDay: $0.dueDay, frequency: $0.frequency,
                    lastPaidDate: $0.lastPaidDate.map { df.string(from: $0) },
                    createdAt: df.string(from: $0.createdAt)
                )
            },
            loanRateChanges: rateChanges.map {
                LoanRateChangeDTO(
                    id: $0.id.uuidString,
                    loanAccountName: $0.loanAccountName,
                    effectiveDate: df.string(from: $0.effectiveDate),
                    newRate: $0.newRate,
                    createdAt: df.string(from: $0.createdAt)
                )
            },
            budgetMonthly: settings.budgetMonthly,
            monthStartDate: settings.monthStartDate,
            faceIdEnabled: settings.faceIdEnabled,
            hideWidgetData: settings.hideWidgetData
        )

        return try? JSONEncoder().encode(data)
    }

    // MARK: - Share JSON

    @MainActor
    static func shareJSON(data: Data, filename: String) {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try? data.write(to: tempURL)

        let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = scene.windows.first(where: { $0.isKeyWindow }),
           let vc = window.rootViewController {
            vc.present(activityVC, animated: true)
        }
    }

    // MARK: - Import

    static func importJSON(data: Data, context: ModelContext) throws {
        let decoder = JSONDecoder()
        let imported = try decoder.decode(ExportData.self, from: data)
        let df = ISO8601DateFormatter()

        // Fetch existing data for deduplication
        let existingCats = try context.fetch(FetchDescriptor<Category>())
        let existingAccs = try context.fetch(FetchDescriptor<Account>())
        let existingTxs = try context.fetch(FetchDescriptor<Transaction>())
        let existingRules = try context.fetch(FetchDescriptor<RecurringRule>())

        // Categories
        for catDto in imported.categories {
            if !existingCats.contains(where: { $0.name == catDto.name }) {
                let type: CategoryType = CategoryType(rawValue: catDto.type) ?? .expense
                context.insert(Category(name: catDto.name, type: type, budget: catDto.budget, emoji: catDto.emoji))
            }
        }

        // Accounts
        for accDto in imported.accounts {
            if !existingAccs.contains(where: { $0.name == accDto.name }) {
                let type: AccountType = AccountType(rawValue: accDto.type) ?? .wallet
                context.insert(Account(
                    name: accDto.name, type: type, dueDay: accDto.dueDay,
                    initialBalance: accDto.initialBalance,
                    accountNumber: accDto.accountNumber ?? "",
                    roi: accDto.roi ?? 0,
                    outstandingBalance: accDto.outstandingBalance ?? 0,
                    initialOutstandingBalance: accDto.initialOutstandingBalance ?? accDto.outstandingBalance ?? 0,
                    emiDueDate: accDto.emiDueDate,
                    tenureRemaining: accDto.tenureRemaining ?? 0,
                    loanStartDate: accDto.loanStartDate.flatMap { df.date(from: $0) },
                    emiAmount: accDto.emiAmount ?? 0
                ))
            }
        }
        
        // Settings (Only update if plausible)
        let settingsResults = try context.fetch(FetchDescriptor<AppSettings>())
        if let settings = settingsResults.first {
            if settings.budgetMonthly == 0 && imported.budgetMonthly > 0 {
                settings.budgetMonthly = imported.budgetMonthly
            }
        }

        // Transactions
        for txDto in imported.transactions {
            if !existingTxs.contains(where: { $0.id.uuidString == txDto.id }) {
                guard let date = df.date(from: txDto.date),
                      let created = df.date(from: txDto.createdAt),
                      let uuid = UUID(uuidString: txDto.id),
                      let type = TransactionType(rawValue: txDto.type) else { continue }
                
                let payRule = txDto.paidFromRuleId.flatMap { UUID(uuidString: $0) }
                
                let tx = Transaction(
                    type: type, amount: txDto.amount, category: txDto.category,
                    account: txDto.account, fromAccount: txDto.fromAccount, toAccount: txDto.toAccount,
                    date: date, note: txDto.note
                )
                tx.id = uuid
                tx.createdAt = created
                tx.paidFromRuleId = payRule
                context.insert(tx)
            }
        }

        // Recurring Rules
        for ruleDto in imported.recurringRules {
            if !existingRules.contains(where: { $0.id.uuidString == ruleDto.id }) {
                guard let uuid = UUID(uuidString: ruleDto.id),
                      let created = df.date(from: ruleDto.createdAt),
                      let type = TransactionType(rawValue: ruleDto.type) else { continue }
                
                let lastPaid = ruleDto.lastPaidDate.flatMap { df.date(from: $0) }
                
                let rule = RecurringRule(
                    type: type, amount: ruleDto.amount, category: ruleDto.category,
                    account: ruleDto.account, fromAccount: ruleDto.fromAccount,
                    toAccount: ruleDto.toAccount, note: ruleDto.note,
                    dueDay: ruleDto.dueDay, frequency: ruleDto.frequency
                )
                rule.id = uuid
                rule.createdAt = created
                rule.lastPaidDate = lastPaid
                context.insert(rule)
            }
        }

        // Loan Rate Changes
        if let rateChangeDtos = imported.loanRateChanges {
            let existingChanges = try context.fetch(FetchDescriptor<LoanRateChange>())
            for dto in rateChangeDtos {
                if !existingChanges.contains(where: { $0.id.uuidString == dto.id }) {
                    guard let uuid = UUID(uuidString: dto.id),
                          let effectiveDate = df.date(from: dto.effectiveDate),
                          let created = df.date(from: dto.createdAt) else { continue }
                    let change = LoanRateChange(
                        loanAccountName: dto.loanAccountName,
                        effectiveDate: effectiveDate,
                        newRate: dto.newRate,
                        createdAt: created
                    )
                    change.id = uuid
                    context.insert(change)
                }
            }
        }

        try context.save()
    }
}
