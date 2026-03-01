import Foundation
import SwiftData

@Model
final class LoanRateChange {
    var id: UUID = UUID()
    var loanAccountName: String
    var effectiveDate: Date
    var newRate: Double
    var createdAt: Date = Date()

    init(
        loanAccountName: String,
        effectiveDate: Date,
        newRate: Double,
        createdAt: Date = Date()
    ) {
        self.id = UUID()
        self.loanAccountName = loanAccountName
        self.effectiveDate = effectiveDate
        self.newRate = newRate
        self.createdAt = createdAt
    }
}
