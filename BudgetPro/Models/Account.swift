import Foundation
import SwiftData

enum AccountType: String, Codable, CaseIterable {
    case bank
    case credit
    case wallet
    case investment
    case insurance
    case loan
    
    var displayName: String {
        switch self {
        case .bank: return "Savings"
        case .insurance: return "Mutual Fund"
        case .loan: return "Loan"
        default: return self.rawValue.capitalized
        }
    }
}

@Model
final class Account {
    @Attribute(.unique) var name: String
    var type: AccountType
    var dueDay: Int?
    var balance: Double
    var initialBalance: Double
    var accountNumber: String = ""
    var createdAt: Date
    // Loan-specific fields
    var roi: Double = 0
    var outstandingBalance: Double = 0
    var initialOutstandingBalance: Double = 0
    var emiDueDate: Int? = nil
    var tenureRemaining: Int = 0
    var loanStartDate: Date? = nil
    var emiAmount: Double = 0

    init(
        name: String,
        type: AccountType,
        dueDay: Int? = nil,
        balance: Double = 0,
        initialBalance: Double = 0,
        accountNumber: String = "",
        roi: Double = 0,
        outstandingBalance: Double = 0,
        initialOutstandingBalance: Double = 0,
        emiDueDate: Int? = nil,
        tenureRemaining: Int = 0,
        loanStartDate: Date? = nil,
        emiAmount: Double = 0,
        createdAt: Date = Date()
    ) {
        self.name = name
        self.type = type
        self.dueDay = dueDay
        self.balance = balance
        self.initialBalance = initialBalance
        self.accountNumber = accountNumber
        self.roi = roi
        self.outstandingBalance = outstandingBalance
        self.initialOutstandingBalance = initialOutstandingBalance
        self.emiDueDate = emiDueDate
        self.tenureRemaining = tenureRemaining
        self.loanStartDate = loanStartDate
        self.emiAmount = emiAmount
        self.createdAt = createdAt
    }

    var isCredit: Bool { type == .credit }
    var isLiability: Bool { type == .credit || type == .loan }
    var isAsset: Bool { type == .bank || type == .wallet || type == .investment || type == .insurance }
}
