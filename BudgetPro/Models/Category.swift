import Foundation
import SwiftData

enum CategoryType: String, Codable, CaseIterable {
    case expense
    case income
    case neutral
}

@Model
final class Category: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var type: CategoryType
    var budget: Double
    var createdAt: Date
    var emoji: String?

    init(id: UUID = UUID(), name: String, type: CategoryType, budget: Double = 0, emoji: String? = nil, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.type = type
        self.budget = budget
        self.emoji = emoji
        self.createdAt = createdAt
    }

    static let defaultExpense = ["Groceries", "Food", "Transport", "Housing", "Maintenance",
                                  "EMI", "Invest", "Subscription", "Tax", "Bills", "Education",
                                  "Health", "Apparels", "Beauty", "Toys", "Electronics", "Gift", "Other"]
    static let defaultIncome = ["Salary", "Cashback", "Reversal", "Interest", "Dividend", "Redeem", "Gift"]
    static let defaultNeutral = ["Transfer"]
    static let systemCategories = ["Opening Balance", "Balance Adjustment"]

    static let emojiMap: [String: String] = [
        "Groceries": "🛒", "Food": "🍽️", "Transport": "🚗", "Housing": "🏠",
        "Salary": "💰", "Cashback": "💸", "Reversal": "↩️", "Gift": "🎁",
        "Maintenance": "🔧", "EMI": "📋", "Invest": "📈", "Transfer": "🔄",
        "Subscription": "📺", "Tax": "🏛️", "Bills": "📄", "Education": "📚",
        "Health": "🏥", "Apparels": "👕", "Beauty": "💅", "Toys": "🧸",
        "Electronics": "📱", "Other": "📦", "Opening Balance": "🏦",
        "Balance Adjustment": "⚖️", "Insurance": "🛡️",
        "Shopping": "🛍️", "Entertainment": "🍿", "Pets": "🐾", "Travel": "✈️",
        "Fitness": "🏋️", "Medical": "⚕️", "Utilities": "💡", "Internet": "🌐",
        "Phone": "📱", "Rent": "🏠", "Mortgage": "🏦", "Car": "🚗", "Fuel": "⛽️",
        "Gas": "⛽️", "Coffee": "☕️", "Snacks": "🍫", "Restaurant": "🍽️",
        "Grocer": "🛒", "Supermarket": "🛒", "Market": "🏪", "Pharmacy": "💊",
        "Doctor": "👨‍⚕️", "Dentist": "🦷", "Hospital": "🏥", "Medicine": "💊",
        "Clothing": "👕", "Shoes": "👟", "Accessories": "💍", "Jewelry": "💍",
        "Gadgets": "📱", "Games": "🎮", "Music": "🎵", "Movies": "🎬",
        "Books": "📚", "Magazines": "📰", "Newspapers": "📰", "Stationery": "✏️",
        "Office": "🏢", "Postage": "📮", "Shipping": "📦", "Donations": "💸",
        "Charity": "💸", "Loans": "💸", "Credit": "💳", "Debt": "💸",
        "Taxes": "🏛️", "Fees": "💸", "Fines": "💸", "Interest": "📈",
        "Dividends": "📈", "Bonus": "💰", "Commission": "💰", "Tips": "💸",
        "Refund": "↩️", "Reimbursement": "↩️", "Pocket Money": "💰",
        "Allowance": "💰", "Childcare": "👶", "Babysitter": "👶",
        "Daycare": "👶", "School": "🏫", "College": "🎓", "University": "🎓",
        "Tuition": "🎓"
    ]

    static func icon(for categoryName: String, storedEmoji: String? = nil) -> String {
        if let stored = storedEmoji, !stored.isEmpty {
            return stored
        }
        if let exactMatch = emojiMap[categoryName] {
            return exactMatch
        }
        
        let lowercasedName = categoryName.lowercased()
        
        for (key, value) in emojiMap {
            if lowercasedName.contains(key.lowercased()) {
                return value
            }
        }
        
        return "📁"
    }
}
