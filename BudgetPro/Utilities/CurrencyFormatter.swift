import Foundation

struct CurrencyFormatter {
    static func format(_ value: Double, masked: Bool = false) -> String {
        if masked { return "••••" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        formatter.groupingSeparator = ","
        return "₹" + (formatter.string(from: NSNumber(value: value)) ?? "0")
    }

    static func formatWhole(_ value: Double, masked: Bool = false) -> String {
        if masked { return "••••" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        formatter.groupingSeparator = ","
        return "₹" + (formatter.string(from: NSNumber(value: value)) ?? "0")
    }

    static func formatShort(_ value: Double) -> String {
        if value >= 10_000_000 { return String(format: "₹%.1fCr", value / 10_000_000) }
        if value >= 100_000 { return String(format: "₹%.1fL", value / 100_000) }
        if value >= 1_000 { return String(format: "₹%.1fk", value / 1_000) }
        return String(format: "₹%.0f", value)
    }
}
