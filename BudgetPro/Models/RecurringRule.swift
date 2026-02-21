import Foundation
import SwiftData

@Model
final class RecurringRule {
    @Attribute(.unique) var id: UUID
    var type: TransactionType
    var amount: Double
    var category: String
    var account: String?
    var fromAccount: String?
    var toAccount: String?
    var note: String
    var dueDay: Int
    var frequency: String // "monthly", "weekly", "yearly"
    var lastPaidDate: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        type: TransactionType,
        amount: Double,
        category: String,
        account: String? = nil,
        fromAccount: String? = nil,
        toAccount: String? = nil,
        note: String = "",
        dueDay: Int = 1,
        frequency: String = "monthly",
        lastPaidDate: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.amount = amount
        self.category = category
        self.account = account
        self.fromAccount = fromAccount
        self.toAccount = toAccount
        self.note = note
        self.dueDay = dueDay
        self.frequency = frequency
        self.lastPaidDate = lastPaidDate
        self.createdAt = createdAt
    }

    /// Determine if this rule is paid for the current cycle
    var isPaidThisCycle: Bool {
        guard let lastPaid = lastPaidDate else { return false }
        let cal = Calendar.current
        return cal.isDate(lastPaid, equalTo: Date(), toGranularity: .month)
    }

    var displayTitle: String {
        note.isEmpty ? category : note
    }
}
