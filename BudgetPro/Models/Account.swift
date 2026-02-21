import Foundation
import SwiftData

enum AccountType: String, Codable, CaseIterable {
    case bank
    case credit
    case wallet
    case investment
    case insurance
    
    var displayName: String {
        switch self {
        case .bank: return "Savings"
        case .insurance: return "Mutual Fund"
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

    init(
        name: String,
        type: AccountType,
        dueDay: Int? = nil,
        balance: Double = 0,
        initialBalance: Double = 0,
        accountNumber: String = "",
        createdAt: Date = Date()
    ) {
        self.name = name
        self.type = type
        self.dueDay = dueDay
        self.balance = balance
        self.initialBalance = initialBalance
        self.accountNumber = accountNumber
        self.createdAt = createdAt
    }

    var isCredit: Bool { type == .credit }
    var isAsset: Bool { type == .bank || type == .wallet || type == .investment || type == .insurance }
}
