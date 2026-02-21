import Foundation
import SwiftData

enum TransactionType: String, Codable, CaseIterable {
    case expense
    case income
    case transfer
}

@Model
final class Transaction {
    @Attribute(.unique) var id: UUID
    var type: TransactionType
    var amount: Double
    var category: String
    var account: String?
    var fromAccount: String?
    var toAccount: String?
    var date: Date
    var note: String
    var paidFromRuleId: UUID?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        type: TransactionType,
        amount: Double,
        category: String,
        account: String? = nil,
        fromAccount: String? = nil,
        toAccount: String? = nil,
        date: Date = Date(),
        note: String = "",
        paidFromRuleId: UUID? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.amount = amount
        self.category = category
        self.account = account
        self.fromAccount = fromAccount
        self.toAccount = toAccount
        self.date = date
        self.note = note
        self.paidFromRuleId = paidFromRuleId
        self.createdAt = createdAt
    }
}
