import Foundation

extension Date {
    var shortFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM"
        return formatter.string(from: self)
    }

    var recordFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: self)
    }

    var mediumFormatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: self)
    }

    var isoString: String {
        ISO8601DateFormatter().string(from: self)
    }

    static func from(iso: String) -> Date? {
        ISO8601DateFormatter().date(from: iso)
    }
}

extension Double {
    var currencyFormatted: String {
        CurrencyFormatter.format(self)
    }

    var currencyWhole: String {
        CurrencyFormatter.formatWhole(self)
    }
}
